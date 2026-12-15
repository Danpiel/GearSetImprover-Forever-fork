// simweights: GearSetImprover's stat weights from wowsims/forever. For each GSI profile in config.json it builds
// one sim setup — the spec's template (buffs, debuffs, consumables, class options, the encounter), then the
// wowsims site's own build, rotation, talents and pre-raid gear set for that spec, a race without weapon or stat
// racials, the targets of an AoE profile — and sims its stat weights (EP), plus the value of hit below and above
// the cap, and for a healer with a throughput share its weights again with mana to spare. The result (JSON) goes
// through tools/weights/update.js into Weights/Profiles_Sim.lua.
//
//	simweights -wowsims <checkout> [-config config.json] [-out sim-weights.json] [-only id,id] [-epci 0.05] [-dry]
//
// -dry builds and checks every setup without simming (no sim runs). See README.md.
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"math"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"slices"
	"sort"
	"strings"
	"time"

	"github.com/wowsims/forever/sim"
	"github.com/wowsims/forever/sim/core"
	"github.com/wowsims/forever/sim/core/proto"
	"github.com/wowsims/forever/sim/siml"
	googleProto "google.golang.org/protobuf/proto"
	"google.golang.org/protobuf/reflect/protoreflect"
)

type Config struct {
	Iterations int                `json:"iterations"`    // the baseline sim's iterations (the report's DPS)
	EpCi       float64            `json:"epCi"`          // the 90% ± each EP runs extra iterations to reach
	MaxMult    int32              `json:"maxMultiplier"` // caps each EP run at this multiple of its 1000-iteration probe
	Seed       int64              `json:"seed"`
	AoELevel   int32              `json:"aoeLevel"` // the level of the targets of a sim with more than one (trash), 0: the setup's
	Caps       []CapRun           `json:"caps"`     // capped stats simmed again without the set's rating and above it
	Groups     map[string]EPGroup `json:"groups"`
	Profiles   []Profile          `json:"profiles"`
}

// CapRun: a stat wowsims weighs only above the set's own value (hit, expertise), simmed again without any of the
// set's rating (what is left is talents') and with Above rating points more, so GSI can place the three points
// on its caps.
type CapRun struct {
	Stat  string  `json:"stat"`
	Above float64 `json:"above"`
}

// CapPoint is a capped stat's weight measured at one point: the next points above the character sheet's total
// percent there (gear, talents, buffs).
type CapPoint struct {
	Run    string  `json:"run"`    // none (without the set's rating), set, above
	Rating float64 `json:"rating"` // the rating on the sheet
	Pct    float64 `json:"pct"`    // the total percent on the sheet
	W      float64 `json:"w"`      // GSI units, against the profile's 1.00 stat
	CI     float64 `json:"ci"`     // its 90% ±
}

// EPGroup is what a kind of spec has weighed, wowsims's stat and pseudo stat names.
type EPGroup struct {
	Stats  []string `json:"stats"`
	Pseudo []string `json:"pseudo"`
}

// Profile is one GSI profile to sim. Paths are wowsims checkout paths under ui/specs.
type Profile struct {
	ID        string   `json:"id"`        // GSI profile id (Profiles_*.lua)
	Name      string   `json:"name"`      // for the report
	Template  string   `json:"template"`  // templates/<name>.json
	Setup     []string `json:"setup"`     // the site's setup files, layered in order (.siml, .build.json)
	APL       string   `json:"apl"`       // the site's rotation (.apl.json, .apl.siml)
	Rotation  string   `json:"rotation"`  // a saved rotation (rotations/<name>.json: talents, targets, APL)
	Gear      string   `json:"gear"`      // the site's gear set (.gear.json, .gear.siml)
	Talents   string   `json:"talents"`   // the site's talents for the spec (presets.ts)
	Race      string   `json:"race"`      // e.g. RaceNightElf
	Targets   int      `json:"targets"`   // 0: the setup's (one)
	Duration  float64  `json:"duration"`  // the fight's length in seconds, 0: the setup's
	Metric    string   `json:"metric"`    // dps, tps or hps
	Reference string   `json:"reference"` // EP reference stat: the profile's 1.00 stat
	Group     string   `json:"group"`
	Caps      bool     `json:"caps"` // also sim the capped stats without the set's rating and above it
	Hit       string   `json:"hit"`  // which hit GSI caps: melee, ranged or spell (default: spell for spell power profiles, else melee)
	// GSI stats (keys) the addon keeps hand-made for this profile, and why: tools/weights/update.js leaves them out, and their cap
	// runs are skipped
	HandMade []string `json:"handMade"`
	Why      string   `json:"why"`
	// Other GSI profiles that take this sim's weights as they are: a healer's AoE profile, as the healing sim (a
	// raid of dummies, the healer on random members) is raid healing for both
	Also []string `json:"also"`
	// A healer's share (0 to 1) of the sim with mana to spare in its weights. The healer's own sim paces its mana
	// and spends all of it, so it values what adds mana; the healer is simmed a second time with so much mana that
	// pacing never holds a cast back, which values what makes heals bigger or sooner. tools/weights/update.js mixes
	// the two by this share. 0: no second sim.
	Throughput float64 `json:"throughput"`
}

// Measured is one sim's stat weights: a healer's sim with mana to spare (Result.Throughput)
type Measured struct {
	Value      float64            `json:"value"` // the HPS
	EP         map[string]float64 `json:"ep"`
	CI         map[string]float64 `json:"ci"`
	Iterations int                `json:"iterations"`
}

type Result struct {
	ID         string                `json:"id"`
	Name       string                `json:"name"`
	Metric     string                `json:"metric"`
	Reference  string                `json:"reference"`
	Value      float64               `json:"value"`                // the setup's DPS, TPS or HPS
	EP         map[string]float64    `json:"ep"`                   // GSI keys and units: rating stats per 1%, weapon DPS per point
	CI         map[string]float64    `json:"ci"`                   // the 90% ± of each, in the same units
	Caps       map[string][]CapPoint `json:"caps,omitempty"`       // capped stats (GSI keys) measured at up to three points
	Throughput *Measured             `json:"throughput,omitempty"` // a healer's sim with mana to spare (Profile.Throughput)
	HitKind    string                `json:"hitKind,omitempty"`
	Iterations int                   `json:"iterations"`
	Setup      SetupInfo             `json:"setup"`
	Notes      []string              `json:"notes,omitempty"`
	Error      string                `json:"error,omitempty"`
	Seconds    float64               `json:"seconds"`
}

type SetupInfo struct {
	Template string   `json:"template"`
	Files    []string `json:"files"`
	Race     string   `json:"race"`
	Talents  string   `json:"talents"`
	Rotation string   `json:"rotation"`
	Gear     []int32  `json:"gear"`
	Targets  int      `json:"targets"`
	Duration float64  `json:"duration"`
}

type Output struct {
	Wowsims    string   `json:"wowsims"`
	Repo       string   `json:"wowsimsRepo,omitempty"` // owner/name on GitHub: the healers sim on a fork with them
	WowsimsAt  string   `json:"wowsimsDate"`
	Date       string   `json:"date"`
	Run        string   `json:"run,omitempty"`
	EpCi       float64  `json:"epCi"`
	Seed       int64    `json:"seed"`
	Profiles   []Result `json:"profiles"`
	ConfigHash string   `json:"configHash,omitempty"`
}

// GSI's stat keys and how many of the wowsims unit make one of GSI's (rating per percent)
var gsiStats = map[string]struct {
	key   string
	scale float64
}{
	"StatStrength": {"Strength", 1}, "StatAgility": {"Agility", 1}, "StatStamina": {"Stamina", 1}, "StatIntellect": {"Intellect", 1},
	"StatSpirit": {"Spirit", 1}, "StatAttackPower": {"AttackPower", 1}, "StatRangedAttackPower": {"RangedAttackPower", 1},
	"StatSpellDamage": {"SpellPower", 1}, "StatHealingPower": {"HealingPower", 1},
	"StatArcaneDamage": {"ArcaneSpellPower", 1}, "StatFireDamage": {"FireSpellPower", 1}, "StatFrostDamage": {"FrostSpellPower", 1},
	"StatHolyDamage": {"HolySpellPower", 1}, "StatNatureDamage": {"NatureSpellPower", 1}, "StatShadowDamage": {"ShadowSpellPower", 1},
	"StatSpellPiercing": {"SpellPenetration", 1}, "StatMP5": {"MP5", 1}, "StatMana": {"Mana", 1},
	"StatHitRating": {"Hit", core.HitRatingPerHitPercent}, "StatCritRating": {"Crit", core.CritRatingPerCritPercent},
	"StatHasteRating": {"Haste", core.HasteRatingPerHastePercent}, "StatExpertiseRating": {"AvoidanceReduction", core.ExpertiseRatingPerExpertisePercent},
	"StatArmorPenetration": {"ArmorPenetration", 1}, "StatDefenseRating": {"Defense", core.DefenseRatingPerDefenseLevel},
	"StatDodgeRating": {"Dodge", core.DodgeRatingPerDodgePercent}, "StatParryRating": {"Parry", core.ParryRatingPerParryPercent},
	"StatBlockRating": {"Block", core.BlockRatingPerBlockPercent}, "StatBlockValue": {"BlockValue", 1}, "StatArmor": {"Armor", 1},
	"StatPhysicalDamage":    {"FlatWeaponDamage", 1},
	"PseudoStatMainHandDps": {"WeaponDamage", 1}, "PseudoStatOffHandDps": {"WeaponDamageOH", 1}, "PseudoStatRangedDps": {"RangedDPS", 1},
	"PseudoStatFeralCombatSkill": {"WeaponSkill", 1}, "PseudoStatMainHandWeaponSkill": {"WeaponSkill", 1},
}

var (
	specsDir  string
	baseDir   string
	simlNames *siml.Names
)

func main() {
	wowsims := flag.String("wowsims", "wowsims", "wowsims/forever checkout")
	cfgFile := flag.String("config", "", "config (default: config.json next to the binary's sources)")
	outFile := flag.String("out", "sim-weights.json", "result JSON")
	only := flag.String("only", "", "profile ids, comma-separated")
	dry := flag.Bool("dry", false, "build and check the setups only, no sims")
	run := flag.String("run", "", "the CI run, for the result")
	epci := flag.Float64("epci", 0, "override the config's EP precision (the 90% ± of each weight)")
	flag.Parse()

	baseDir, _ = os.Getwd()
	if *cfgFile == "" {
		*cfgFile = filepath.Join(baseDir, "config.json")
	}
	baseDir = filepath.Dir(*cfgFile)
	specsDir = filepath.Join(*wowsims, "ui", "specs")
	sim.RegisterAll()
	var err error
	if simlNames, err = siml.DefaultNames(); err != nil {
		fail("siml names: %v", err)
	}
	var cfg Config
	data, err := os.ReadFile(*cfgFile)
	if err != nil {
		fail("%v", err)
	}
	if err := json.Unmarshal(data, &cfg); err != nil {
		fail("config: %v", err)
	}
	if *epci > 0 {
		cfg.EpCi = *epci
	}
	want := map[string]bool{}
	for _, id := range strings.Split(*only, ",") {
		if id != "" {
			want[id] = true
		}
	}
	out := Output{Wowsims: gitRev(*wowsims, "%H"), Repo: gitRepo(*wowsims), WowsimsAt: gitRev(*wowsims, "%cs"), Date: time.Now().UTC().Format("2006-01-02"),
		Run: *run, EpCi: cfg.EpCi, Seed: cfg.Seed}
	failed := 0
	for _, p := range cfg.Profiles {
		if len(want) > 0 && !want[p.ID] {
			continue
		}
		start := time.Now()
		res := Result{ID: p.ID, Name: p.Name, Metric: p.Metric, Reference: gsiKey(p.Reference)}
		req, info, notes, err := buildRequest(p)
		// GSI's AoE profiles are for trash packs (their caps: 6% melee hit, 4.5% expertise), not for several bosses
		if err == nil && cfg.AoELevel > 0 && len(req.GetEncounter().GetTargets()) > 1 {
			for _, t := range req.Encounter.Targets {
				t.Level = cfg.AoELevel
			}
			notes = append(notes, fmt.Sprintf("targets at level %d (trash)", cfg.AoELevel))
		}
		res.Setup, res.Notes = info, notes
		if err == nil && !*dry {
			err = weigh(&cfg, p, req, &res)
		}
		if err != nil {
			res.Error = err.Error()
			failed++
		}
		res.Seconds = math.Round(time.Since(start).Seconds()*10) / 10
		out.Profiles = append(out.Profiles, res)
		for _, id := range p.Also {
			alias := res
			alias.ID = id
			alias.Notes = append([]string{"the weights of " + p.ID + ": the same sim"}, res.Notes...)
			out.Profiles = append(out.Profiles, alias)
		}
		status := "ok"
		if res.Error != "" {
			status = "FAILED: " + res.Error
		}
		sheet := ""
		if req != nil {
			// the set's own hit and expertise, rating and total percent: where the cap runs start
			if st, err := sheetOf(req); err == nil {
				for _, c := range cfg.Caps {
					if sv, ok := proto.Stat_value[c.Stat]; ok {
						sheet += fmt.Sprintf(", %s %.0f (%.1f%%)", gsiKey(c.Stat), at(st.GetStats(), sv), pctOf(st, proto.Stat(sv), hitKindOf(p)))
					}
				}
			}
			if p.Throughput > 0 {
				if st, err := sheetOf(manaToSpare(req)); err == nil {
					sheet += fmt.Sprintf(", %.0f%% with mana to spare (%.0f mana)", p.Throughput*100, at(st.GetStats(), int32(proto.Stat_StatMana)))
				}
			}
		}
		fmt.Fprintf(os.Stderr, "%-28s %-26s %s %d items, %d APL rows, talents %s, %d target(s)%s, %.0fs: %s\n", p.ID, p.Name,
			strings.TrimPrefix(info.Race, "Race"), worn(info.Gear), aplRows(req), info.Talents, info.Targets, sheet, res.Seconds, status)
		for _, n := range notes {
			fmt.Fprintf(os.Stderr, "    note: %s\n", n)
		}
	}
	if !*dry {
		b, _ := json.MarshalIndent(out, "", " ")
		if err := os.WriteFile(*outFile, append(b, '\n'), 0o644); err != nil {
			fail("%v", err)
		}
	}
	if failed > 0 {
		fmt.Fprintf(os.Stderr, "%d profile(s) failed\n", failed)
		os.Exit(1)
	}
}

func fail(f string, a ...any) {
	fmt.Fprintf(os.Stderr, f+"\n", a...)
	os.Exit(2)
}

// gitRepo is the checkout's GitHub repository (owner/name), from its origin
func gitRepo(dir string) string {
	b, err := exec.Command("git", "-C", dir, "remote", "get-url", "origin").Output()
	if err != nil {
		return ""
	}
	u := strings.TrimSuffix(strings.TrimSpace(string(b)), ".git")
	if i := strings.Index(u, "github.com"); i >= 0 {
		return strings.TrimLeft(u[i+len("github.com"):], ":/")
	}
	return ""
}

func gitRev(dir, format string) string {
	b, err := exec.Command("git", "-C", dir, "log", "-1", "--format="+format).Output()
	if err != nil {
		return ""
	}
	return strings.TrimSpace(string(b))
}

func gsiKey(stat string) string {
	if s, ok := gsiStats[stat]; ok {
		return s.key
	}
	return stat
}

func worn(ids []int32) int {
	n := 0
	for _, id := range ids {
		if id != 0 {
			n++
		}
	}
	return n
}

func aplRows(req *proto.RaidSimRequest) int {
	if req == nil {
		return 0
	}
	return len(req.Raid.Parties[0].Players[0].GetRotation().GetPriorityList())
}

// ---------------------------------------------------------------------------------------------------------------
// The setup

func readSpecFile(p string) ([]byte, error) {
	return os.ReadFile(filepath.Join(specsDir, filepath.FromSlash(p)))
}

// parseSIML reads a SIML file of the site's (a setup, an APL or a gear set) with the files its use lines name.
func parseSIML(p string) (*siml.File, error) {
	data, err := readSpecFile(p)
	if err != nil {
		return nil, err
	}
	open := func(q string) ([]byte, error) { return readSpecFile(path.Clean(q)) }
	f, err := siml.Parse(p, data, simlNames, open)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", p, err)
	}
	return f, nil
}

func setupOf(p string) (*proto.IndividualSimSettings, []string, error) {
	if strings.HasSuffix(p, ".siml") {
		f, err := parseSIML(p)
		if err != nil {
			return nil, nil, err
		}
		return f.Settings, nil, nil
	}
	data, err := readSpecFile(p)
	if err != nil {
		return nil, nil, err
	}
	s := &proto.IndividualSimSettings{}
	notes, err := unmarshalTolerant(data, s)
	return s, notes, err
}

func aplOf(p string) (*proto.APLRotation, error) {
	if strings.HasSuffix(p, ".siml") {
		f, err := parseSIML(p)
		if err != nil {
			return nil, err
		}
		return f.Settings.GetPlayer().GetRotation(), nil
	}
	data, err := readSpecFile(p)
	if err != nil {
		return nil, err
	}
	r := &proto.APLRotation{}
	_, err = unmarshalTolerant(data, r)
	return r, err
}

func gearOf(p string) (*proto.EquipmentSpec, error) {
	if strings.HasSuffix(p, ".siml") {
		f, err := parseSIML(p)
		if err != nil {
			return nil, err
		}
		return f.Equipment(), nil
	}
	data, err := readSpecFile(p)
	if err != nil {
		return nil, err
	}
	e := &proto.EquipmentSpec{}
	_, err = unmarshalTolerant(data, e)
	return e, err
}

// savedRotation is a rotation file of rotations/: written from a class guide, with its talents and targets.
type savedRotation struct {
	Name     string          `json:"name"`
	URL      string          `json:"url"`
	Targets  int             `json:"targets"`
	Talents  string          `json:"talents"`
	Rotation json.RawMessage `json:"rotation"`
}

// overlay sets every field src has set on dst (a whole message or list replaces dst's)
func overlay(dst, src googleProto.Message) {
	if src == nil || dst == nil {
		return
	}
	s := googleProto.Clone(src).ProtoReflect()
	d := dst.ProtoReflect()
	s.Range(func(fd protoreflect.FieldDescriptor, v protoreflect.Value) bool {
		d.Set(fd, v)
		return true
	})
}

func hasItems(e *proto.EquipmentSpec) bool {
	for _, it := range e.GetItems() {
		if it.GetId() != 0 {
			return true
		}
	}
	return false
}

func buildRequest(p Profile) (*proto.RaidSimRequest, SetupInfo, []string, error) {
	info := SetupInfo{Template: p.Template}
	var notes []string
	if k := hitKindOf(p); k != "melee" && k != "ranged" && k != "spell" {
		return nil, info, nil, fmt.Errorf("unknown hit %q: melee, ranged or spell", k)
	}
	if p.Throughput < 0 || p.Throughput > 1 || (p.Throughput > 0 && p.Metric != "hps") {
		return nil, info, nil, fmt.Errorf("throughput %v: a healer's share, 0 to 1", p.Throughput)
	}
	data, err := os.ReadFile(filepath.Join(baseDir, "templates", p.Template+".json"))
	if err != nil {
		return nil, info, nil, err
	}
	req := &proto.RaidSimRequest{}
	n, err := unmarshalTolerant(data, req)
	notes = append(notes, prefix("template "+p.Template, n)...)
	if err != nil {
		return nil, info, notes, fmt.Errorf("template %s: %w", p.Template, err)
	}
	if len(req.GetRaid().GetParties()) == 0 || len(req.Raid.Parties[0].Players) == 0 {
		return nil, info, notes, fmt.Errorf("template %s has no player", p.Template)
	}
	pl := req.Raid.Parties[0].Players[0]
	// the site's setup files: their player fields, buffs, debuffs and encounter over the template's
	for _, f := range p.Setup {
		s, n, err := setupOf(f)
		notes = append(notes, prefix(f, n)...)
		if err != nil {
			return nil, info, notes, err
		}
		if s.Player != nil {
			if !hasItems(s.Player.Equipment) {
				s.Player.Equipment = nil
			}
			if len(s.Player.GetRotation().GetPriorityList()) == 0 {
				s.Player.Rotation = nil
			}
			overlay(pl, s.Player)
		}
		if s.RaidBuffs != nil {
			req.Raid.Buffs = s.RaidBuffs
		}
		if s.PartyBuffs != nil {
			req.Raid.Parties[0].Buffs = s.PartyBuffs
		}
		if s.Debuffs != nil {
			req.Raid.Debuffs = s.Debuffs
		}
		if s.Encounter != nil && len(s.Encounter.Targets) > 0 {
			req.Encounter = s.Encounter
		}
		if s.TargetDummies > 0 {
			req.Raid.TargetDummies = s.TargetDummies
		}
		info.Files = append(info.Files, f)
	}
	// A healer's raid to heal: target dummies in the raid's empty slots. Templates keep only the healer's party,
	// so add parties for them (as simbot does).
	if req.Raid.TargetDummies > 0 {
		need := (1 + req.Raid.TargetDummies + 4) / 5
		for int32(len(req.Raid.Parties)) < need {
			req.Raid.Parties = append(req.Raid.Parties, &proto.Party{})
		}
		req.Raid.NumActiveParties = max(req.Raid.NumActiveParties, need)
	}
	if p.APL != "" {
		r, err := aplOf(p.APL)
		if err != nil {
			return nil, info, notes, err
		}
		pl.Rotation = r
		info.Files = append(info.Files, p.APL)
		info.Rotation = p.APL
	}
	if p.Gear != "" {
		g, err := gearOf(p.Gear)
		if err != nil {
			return nil, info, notes, err
		}
		pl.Equipment = g
		info.Files = append(info.Files, p.Gear)
	}
	if p.Talents != "" {
		pl.TalentsString = p.Talents
	}
	targets := p.Targets
	if p.Rotation != "" {
		data, err := os.ReadFile(filepath.Join(baseDir, "rotations", p.Rotation+".json"))
		if err != nil {
			return nil, info, notes, err
		}
		var sr savedRotation
		if err := json.Unmarshal(data, &sr); err != nil {
			return nil, info, notes, fmt.Errorf("rotation %s: %w", p.Rotation, err)
		}
		r := &proto.APLRotation{}
		n, err := unmarshalTolerant(sr.Rotation, r)
		notes = append(notes, prefix("rotation "+p.Rotation, n)...)
		if err != nil {
			return nil, info, notes, fmt.Errorf("rotation %s: %w", p.Rotation, err)
		}
		pl.Rotation = r
		if sr.Talents != "" {
			pl.TalentsString = sr.Talents
		}
		if targets == 0 {
			targets = sr.Targets
		}
		info.Rotation = sr.Name + " (" + sr.URL + ")"
	}
	if p.Race != "" {
		r, ok := proto.Race_value[p.Race]
		if !ok {
			return nil, info, notes, fmt.Errorf("unknown race %s", p.Race)
		}
		pl.Race = proto.Race(r)
	}
	if pl.Rotation != nil {
		pl.Rotation.Type = proto.APLRotation_TypeAPL
	}
	if targets > 1 {
		setTargets(req.Encounter, targets)
	}
	if p.Duration > 0 {
		req.Encounter.Duration = p.Duration
	}
	if len(pl.GetRotation().GetPriorityList()) == 0 {
		return nil, info, notes, fmt.Errorf("no rotation")
	}
	if !hasItems(pl.Equipment) {
		return nil, info, notes, fmt.Errorf("no gear")
	}
	info.Race = pl.Race.String()
	info.Talents = pl.TalentsString
	info.Targets = len(req.Encounter.GetTargets())
	info.Duration = req.Encounter.GetDuration()
	for _, it := range pl.Equipment.GetItems() {
		info.Gear = append(info.Gear, it.GetId())
		if id := it.GetId(); id != 0 && core.GetItemByID(id) == nil {
			notes = append(notes, fmt.Sprintf("item %d is not in this wowsims's database", id))
		}
	}
	req.SimOptions = &proto.SimOptions{Iterations: 1000, RandomSeed: 1}
	return req, info, notes, nil
}

func prefix(p string, notes []string) []string {
	out := make([]string, len(notes))
	for i, n := range notes {
		out[i] = p + ": " + n
	}
	return out
}

func setTargets(enc *proto.Encounter, n int) {
	if enc == nil || len(enc.Targets) == 0 || n < 1 {
		return
	}
	first := enc.Targets[0]
	enc.Targets = enc.Targets[:0]
	for i := range n {
		t := googleProto.Clone(first).(*proto.Target)
		if i > 0 && t.Name != "" {
			t.Name = fmt.Sprintf("%s %d", first.Name, i+1)
		}
		enc.Targets = append(enc.Targets, t)
	}
}

// ---------------------------------------------------------------------------------------------------------------
// The sims

func statsOf(names []string) ([]proto.Stat, []proto.PseudoStat, error) {
	var st []proto.Stat
	var ps []proto.PseudoStat
	for _, n := range names {
		if v, ok := proto.Stat_value[n]; ok {
			st = append(st, proto.Stat(v))
		} else if v, ok := proto.PseudoStat_value[n]; ok {
			ps = append(ps, proto.PseudoStat(v))
		} else {
			return nil, nil, fmt.Errorf("unknown stat %s", n)
		}
	}
	return st, ps, nil
}

func values(res *proto.StatWeightsResult, metric string) *proto.StatWeightValues {
	switch metric {
	case "tps":
		return res.GetTps()
	case "hps":
		return res.GetHps()
	}
	return res.GetDps()
}

func at(xs []float64, i int32) float64 {
	if int(i) < len(xs) {
		return xs[i]
	}
	return 0
}

func epRequest(cfg *Config, p Profile, req *proto.RaidSimRequest, stats []proto.Stat, pseudo []proto.PseudoStat, ref proto.Stat) *proto.StatWeightsRequest {
	metrics := []proto.StatWeightsTargetMetric{proto.StatWeightsTargetMetric_StatWeightsTargetMetricDps}
	switch p.Metric {
	case "tps":
		metrics = []proto.StatWeightsTargetMetric{proto.StatWeightsTargetMetric_StatWeightsTargetMetricTps}
	case "hps":
		metrics = []proto.StatWeightsTargetMetric{proto.StatWeightsTargetMetric_StatWeightsTargetMetricHps}
	}
	swr := &proto.StatWeightsRequest{
		Player:             googleProto.Clone(req.Raid.Parties[0].Players[0]).(*proto.Player),
		RaidBuffs:          req.Raid.Buffs,
		PartyBuffs:         req.Raid.Parties[0].Buffs,
		Debuffs:            req.Raid.Debuffs,
		Encounter:          req.Encounter,
		Tanks:              req.Raid.Tanks,
		SimOptions:         &proto.SimOptions{Iterations: int32(cfg.Iterations), RandomSeed: cfg.Seed},
		StatsToWeigh:       stats,
		PseudoStatsToWeigh: pseudo,
		EpReferenceStat:    ref,
		HpsReferenceStat:   ref,
		Target:             &proto.StatWeightsTarget{EpCi: cfg.EpCi, MaxIterationMultiplier: cfg.MaxMult, Metrics: metrics},
	}
	// A healer heals the raid's target dummies, which only the request's raid carries: without it the stat
	// weights sims run the healer alone, with no one to heal, and every weight reads 0.
	if p.Metric == "hps" {
		swr.Raid = req.Raid
	}
	return swr
}

func runEP(swr *proto.StatWeightsRequest) (res *proto.StatWeightsResult, err error) {
	defer func() {
		if r := recover(); r != nil {
			err = fmt.Errorf("stat weights crashed: %v", r)
		}
	}()
	res = core.StatWeights(swr)
	if res.GetError() != nil {
		return nil, fmt.Errorf("stat weights: %s", res.GetError().GetMessage())
	}
	return res, nil
}

// epOf reads a stat's EP (per wowsims unit, against the reference) and its 90% ± from a result. WeightsStdev is the
// spread of single paired samples, so the ± of their mean divides it by √samples, as wowsims's own top-up does
// (planStatWeightTopUp).
func epOf(out *proto.StatWeightsResult, v *proto.StatWeightValues, stat int32, pseudo bool, ref proto.Stat) (float64, float64) {
	w, sd := v.GetWeights(), v.GetWeightsStdev()
	r := at(w.GetStats(), int32(ref))
	if r == 0 {
		return 0, 0
	}
	weight, spread, samples := at(w.GetStats(), stat), at(sd.GetStats(), stat), at(out.GetSampleCounts().GetStats(), stat)
	if pseudo {
		weight, spread, samples = at(w.GetPseudoStats(), stat), at(sd.GetPseudoStats(), stat), at(out.GetSampleCounts().GetPseudoStats(), stat)
	}
	if samples < 1 {
		samples = 1
	}
	return weight / r, z90 * spread / math.Abs(r) / math.Sqrt(samples)
}

// z90 is the normal quantile of a two-sided 90% interval, the ± every weight here carries. Kept here: wowsims
// moved its own copy from core (StatWeightZ90) to core/rounds (Z90) in December 2026.
const z90 = 1.645

// sheetOf is the player's character sheet: gear, enchants, talents, buffs and consumables
func sheetOf(req *proto.RaidSimRequest) (*proto.UnitStats, error) {
	cs := core.ComputeStats(&proto.ComputeStatsRequest{Raid: req.Raid, Encounter: req.Encounter, SkipRotation: true})
	if cs.GetErrorResult() != "" {
		return nil, fmt.Errorf("compute stats: %s", cs.GetErrorResult())
	}
	parties := cs.GetRaidStats().GetParties()
	if len(parties) == 0 || len(parties[0].GetPlayers()) == 0 {
		return nil, fmt.Errorf("compute stats: no player")
	}
	return parties[0].GetPlayers()[0].GetFinalStats(), nil
}

// hitKindOf: which hit GSI caps for the profile: the config's own, else spell hit for a spell power profile
// (wowsims's StatSpellDamage), else melee
func hitKindOf(p Profile) string {
	if p.Hit != "" {
		return p.Hit
	}
	if p.Reference == "StatSpellDamage" {
		return "spell"
	}
	return "melee"
}

// pctOf is a capped stat's total percent on the sheet, the number GSI's caps compare: melee, ranged or spell hit
// (the best school's, which holds the spec's school talents) for hit, and expertise
func pctOf(sheet *proto.UnitStats, stat proto.Stat, hitKind string) float64 {
	ps := sheet.GetPseudoStats()
	get := func(s proto.PseudoStat) float64 { return at(ps, int32(s)) }
	if stat == proto.Stat_StatExpertiseRating {
		return get(proto.PseudoStat_PseudoStatExpertisePercent)
	}
	switch hitKind {
	case "ranged":
		return get(proto.PseudoStat_PseudoStatRangedHitPercent)
	case "spell":
		best := get(proto.PseudoStat_PseudoStatSpellHitPercent)
		for _, s := range []proto.PseudoStat{proto.PseudoStat_PseudoStatSchoolHitPercentArcane, proto.PseudoStat_PseudoStatSchoolHitPercentFire,
			proto.PseudoStat_PseudoStatSchoolHitPercentFrost, proto.PseudoStat_PseudoStatSchoolHitPercentHoly,
			proto.PseudoStat_PseudoStatSchoolHitPercentNature, proto.PseudoStat_PseudoStatSchoolHitPercentShadow} {
			best = max(best, get(s))
		}
		return best
	}
	return get(proto.PseudoStat_PseudoStatMeleeHitPercent)
}

// withBonus is the request with a stat moved by delta rating points on the player
func withBonus(req *proto.RaidSimRequest, stat proto.Stat, delta float64) *proto.RaidSimRequest {
	r := googleProto.Clone(req).(*proto.RaidSimRequest)
	pl := r.Raid.Parties[0].Players[0]
	if pl.BonusStats == nil {
		pl.BonusStats = &proto.UnitStats{}
	}
	for len(pl.BonusStats.Stats) <= int(stat) {
		pl.BonusStats.Stats = append(pl.BonusStats.Stats, 0)
	}
	pl.BonusStats.Stats[stat] += delta
	return r
}

func round2(v float64) float64 { return math.Round(v*100) / 100 }

// throughputMana is the mana a healer's sim with mana to spare adds: far more than a fight spends, so the mana left
// stays above the pacing line (full at the pull, empty at the end, 10% under it) and no cast waits, and Spirit, MP5
// and the mana of Intellect add nothing to the healing
const throughputMana = 1e6

// manaToSpare is a healer's setup with throughputMana more mana and without incoming damage, where the wowsims has
// it (Raid.target_dummy_damage, on the healing fork): heals that only fill the health hits take away would put a
// cap on the healing a sim of how much a healer can heal measures. The field is found by name, so the tool still
// builds against a wowsims without it.
func manaToSpare(req *proto.RaidSimRequest) *proto.RaidSimRequest {
	r := withBonus(req, proto.Stat_StatMana, throughputMana)
	raid := r.Raid.ProtoReflect()
	if fd := raid.Descriptor().Fields().ByName("target_dummy_damage"); fd != nil {
		raid.Clear(fd)
	}
	return r
}

// measure sims the setup's own DPS, TPS or HPS (for the report) and the stat weights of the profile's group: the
// EP in GSI keys and units against the reference stat, each one's 90% ±, and the most iterations a stat took
func measure(cfg *Config, p Profile, req *proto.RaidSimRequest, stats []proto.Stat, pseudo []proto.PseudoStat, ref proto.Stat) (Measured, error) {
	var res Measured
	base := googleProto.Clone(req).(*proto.RaidSimRequest)
	base.SimOptions = &proto.SimOptions{Iterations: int32(cfg.Iterations), RandomSeed: cfg.Seed}
	sr := core.RunRaidSimConcurrent(base)
	if sr.GetError() != nil {
		return res, fmt.Errorf("sim: %s", sr.GetError().GetMessage())
	}
	m := sr.GetRaidMetrics().GetParties()[0].GetPlayers()[0]
	res.Value = round2(m.GetDps().GetAvg())
	switch p.Metric {
	case "tps":
		res.Value = round2(m.GetThreat().GetAvg())
	case "hps":
		res.Value = round2(m.GetHps().GetAvg())
	}

	out, err := runEP(epRequest(cfg, p, req, stats, pseudo, ref))
	if err != nil {
		return res, err
	}
	// wowsims reads every EP of a metric as 0 when the reference stat's own weight cannot be told from 0: a
	// result, not weights
	if d := out.GetDroppedMetrics(); len(d) > 0 {
		return res, fmt.Errorf("the reference stat %s changed nothing (%v): no weights", p.Reference, d)
	}
	v := values(out, p.Metric)
	res.EP, res.CI = map[string]float64{}, map[string]float64{}
	for _, s := range stats {
		g := gsiStats[s.String()]
		ep, ci := epOf(out, v, int32(s), false, ref)
		if g.key == "" {
			continue
		}
		res.EP[g.key] = round2(ep * g.scale)
		res.CI[g.key] = round2(ci * g.scale)
	}
	for _, s := range pseudo {
		g := gsiStats[s.String()]
		ep, ci := epOf(out, v, int32(s), true, ref)
		if g.key == "" {
			continue
		}
		res.EP[g.key] = round2(ep * g.scale)
		res.CI[g.key] = round2(ci * g.scale)
	}
	for _, n := range out.GetSampleCounts().GetStats() {
		res.Iterations = max(res.Iterations, int(n))
	}
	return res, nil
}

func weigh(cfg *Config, p Profile, req *proto.RaidSimRequest, res *Result) error {
	group, ok := cfg.Groups[p.Group]
	if !ok {
		return fmt.Errorf("unknown group %s", p.Group)
	}
	stats, pseudo, err := statsOf(append(append([]string{}, group.Stats...), group.Pseudo...))
	if err != nil {
		return err
	}
	refV, ok := proto.Stat_value[p.Reference]
	if !ok {
		return fmt.Errorf("unknown reference %s", p.Reference)
	}
	ref := proto.Stat(refV)

	m, err := measure(cfg, p, req, stats, pseudo, ref)
	if err != nil {
		return err
	}
	res.Value, res.EP, res.CI, res.Iterations = m.Value, m.EP, m.CI, m.Iterations
	if p.Throughput > 0 {
		t, err := measure(cfg, p, manaToSpare(req), stats, pseudo, ref)
		if err != nil {
			return fmt.Errorf("with mana to spare: %w", err)
		}
		res.Throughput = &t
	}

	// Hit and expertise are weighed only above the set's own value (the next points): a set at the cap reads about 0,
	// which is not what they are worth to someone below it. So each is simmed again without any of the set's rating
	// (only talents' percent is left: never below 0 rating, where the next points only bring the stat back up to
	// nothing) and with more of it. Each point keeps its total percent on the sheet, so GSI can place it on its own
	// caps and tiers (ApplySimWeights): a rogue set at 14% hit lowered by 5% is still past the 9% yellow cap.
	if p.Caps {
		res.HitKind = hitKindOf(p)
		res.Caps = map[string][]CapPoint{}
		base, err := sheetOf(req)
		if err != nil {
			return err
		}
		for _, c := range cfg.Caps {
			sv, ok := proto.Stat_value[c.Stat]
			if !ok {
				return fmt.Errorf("unknown cap stat %s", c.Stat)
			}
			stat := proto.Stat(sv)
			weighed := false
			for _, s := range stats {
				weighed = weighed || s == stat
			}
			if !weighed {
				continue
			}
			g := gsiStats[c.Stat]
			if slices.Contains(p.HandMade, g.key) {
				continue
			}
			have := at(base.GetStats(), int32(stat))
			points := []CapPoint{{Run: "set", Rating: round2(have), Pct: round2(pctOf(base, stat, res.HitKind)), W: res.EP[g.key], CI: res.CI[g.key]}}
			for _, side := range []struct {
				run   string
				delta float64
			}{{"none", -math.Max(have, 0)}, {"above", c.Above}} {
				if side.delta == 0 {
					continue
				}
				r := withBonus(req, stat, side.delta)
				st, err := sheetOf(r)
				if err != nil {
					return err
				}
				o, err := runEP(epRequest(cfg, p, r, []proto.Stat{stat}, nil, ref))
				if err != nil {
					return fmt.Errorf("%s %+.0f: %w", g.key, side.delta, err)
				}
				ep, ci := epOf(o, values(o, p.Metric), int32(stat), false, ref)
				points = append(points, CapPoint{Run: side.run, Rating: round2(at(st.GetStats(), int32(stat))),
					Pct: round2(pctOf(st, stat, res.HitKind)), W: round2(ep * g.scale), CI: round2(ci * g.scale)})
			}
			sort.Slice(points, func(i, j int) bool { return points[i].Pct < points[j].Pct })
			res.Caps[g.key] = points
		}
	}
	return nil
}
