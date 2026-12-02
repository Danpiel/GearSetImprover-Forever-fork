module gsi/simweights

go 1.27.0

require (
	github.com/wowsims/forever v0.0.0
	google.golang.org/protobuf v1.36.12
)

// The wowsims/forever checkout the sims run on: the workflow clones it here (see README.md).
replace github.com/wowsims/forever => ./wowsims
