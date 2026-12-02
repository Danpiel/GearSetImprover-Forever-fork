package main

// Reading the spec templates (wowsims.com Export → CLI at some wowsims version) with a newer wowsims: upstream
// changes the type of a field now and then (a bool became a tristate enum), so a template that does not read is
// fitted to the current protos and read again. Each fix is a note in the report. From simbot (simrun/template.go).

import (
	"encoding/json"
	"fmt"
	"math"
	"slices"

	"google.golang.org/protobuf/encoding/protojson"
	googleProto "google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
)

func unmarshalTolerant(data []byte, m googleProto.Message) ([]string, error) {
	opts := protojson.UnmarshalOptions{DiscardUnknown: true}
	err := opts.Unmarshal(data, m)
	if err == nil {
		return nil, nil
	}
	var tree any
	if json.Unmarshal(data, &tree) != nil {
		return nil, err
	}
	obj, ok := tree.(map[string]any)
	if !ok {
		return nil, err
	}
	var notes []string
	repairMessage(m.ProtoReflect().Descriptor(), obj, "", &notes)
	fixed, merr := json.Marshal(obj)
	if merr != nil {
		return nil, err
	}
	googleProto.Reset(m)
	if err2 := opts.Unmarshal(fixed, m); err2 != nil {
		return notes, fmt.Errorf("%w (and after repairs: %v)", err, err2)
	}
	slices.Sort(notes)
	return notes, nil
}

func repairMessage(md protoreflect.MessageDescriptor, obj map[string]any, path string, notes *[]string) {
	for key, val := range obj {
		fd := md.Fields().ByJSONName(key)
		if fd == nil {
			fd = md.Fields().ByTextName(key)
		}
		if fd == nil || val == nil {
			continue
		}
		p := key
		if path != "" {
			p = path + "." + key
		}
		switch {
		case fd.IsMap():
			m, ok := val.(map[string]any)
			if !ok {
				drop(notes, p, val, "not an object")
				delete(obj, key)
				continue
			}
			for k, v := range m {
				if nv, keep := repairValue(fd.MapValue(), v, p+"["+k+"]", notes); keep {
					m[k] = nv
				} else {
					delete(m, k)
				}
			}
		case fd.IsList():
			list, ok := val.([]any)
			if !ok {
				drop(notes, p, val, "not a list")
				delete(obj, key)
				continue
			}
			out := list[:0]
			for i, v := range list {
				if nv, keep := repairValue(fd, v, fmt.Sprintf("%s[%d]", p, i), notes); keep {
					out = append(out, nv)
				}
			}
			obj[key] = out
		default:
			if nv, keep := repairValue(fd, val, p, notes); keep {
				obj[key] = nv
			} else {
				delete(obj, key)
			}
		}
	}
}

func repairValue(fd protoreflect.FieldDescriptor, val any, p string, notes *[]string) (any, bool) {
	if val == nil {
		return nil, true
	}
	switch fd.Kind() {
	case protoreflect.MessageKind, protoreflect.GroupKind:
		if wellKnownJSON[fd.Message().FullName()] {
			return val, true
		}
		obj, ok := val.(map[string]any)
		if !ok {
			drop(notes, p, val, "not an object")
			return nil, false
		}
		repairMessage(fd.Message(), obj, p, notes)
		return obj, true
	case protoreflect.EnumKind:
		values := fd.Enum().Values()
		switch x := val.(type) {
		case string:
			if values.ByName(protoreflect.Name(x)) != nil {
				return x, true
			}
		case float64:
			if x == math.Trunc(x) {
				return x, true
			}
		case bool:
			n := protoreflect.EnumNumber(0)
			if x {
				n = 1
			}
			if v := values.ByNumber(n); v != nil {
				*notes = append(*notes, fmt.Sprintf("%s: %v → %s", p, x, v.Name()))
				return string(v.Name()), true
			}
		}
		drop(notes, p, val, "not a "+string(fd.Enum().Name()))
		return nil, false
	case protoreflect.BoolKind:
		switch x := val.(type) {
		case bool:
			return x, true
		case float64:
			*notes = append(*notes, fmt.Sprintf("%s: %v → %v", p, x, x != 0))
			return x != 0, true
		}
		drop(notes, p, val, "not a bool")
		return nil, false
	case protoreflect.StringKind, protoreflect.BytesKind:
		if _, ok := val.(string); ok {
			return val, true
		}
		drop(notes, p, val, "not a string")
		return nil, false
	case protoreflect.FloatKind, protoreflect.DoubleKind:
		switch x := val.(type) {
		case float64, string:
			return x, true
		case bool:
			return boolNumber(notes, p, x), true
		}
		drop(notes, p, val, "not a number")
		return nil, false
	default:
		switch x := val.(type) {
		case float64:
			if x != math.Trunc(x) {
				*notes = append(*notes, fmt.Sprintf("%s: %v → %v", p, x, math.Round(x)))
				return math.Round(x), true
			}
			return x, true
		case string:
			return x, true
		case bool:
			return boolNumber(notes, p, x), true
		}
		drop(notes, p, val, "not an integer")
		return nil, false
	}
}

var wellKnownJSON = map[protoreflect.FullName]bool{}

func init() {
	for _, n := range []string{"Any", "Timestamp", "Duration", "Struct", "Value", "ListValue", "FieldMask", "Empty",
		"DoubleValue", "FloatValue", "Int64Value", "UInt64Value", "Int32Value", "UInt32Value", "BoolValue", "StringValue", "BytesValue"} {
		wellKnownJSON[protoreflect.FullName("google.protobuf."+n)] = true
	}
}

func boolNumber(notes *[]string, p string, b bool) float64 {
	n := 0.0
	if b {
		n = 1
	}
	*notes = append(*notes, fmt.Sprintf("%s: %v → %v", p, b, n))
	return n
}

func drop(notes *[]string, p string, val any, why string) {
	v, _ := json.Marshal(val)
	s := string(v)
	if len(s) > 40 {
		s = s[:40] + "…"
	}
	*notes = append(*notes, fmt.Sprintf("%s: %s dropped (%s)", p, s, why))
}
