# Metal laboratory

Run `./build.sh` with Xcode's Metal toolchain. It creates separate AIR and
metallib files. On the intended physical machine, run
`xcrun swift Run.swift .build/Smoke.metallib` to check function loading,
pipeline creation, submission, completion and each output word.

The independent CI workflow checks shader and runner compilation. The workload
runs on the default Metal device when invoked manually. Record the physical
machine, selected GPU, OS and shader hash alongside its output.

Broader feature coverage uses per-feature fixtures and independent validation.
The workspace research index points to the earlier Enhanced Metal probes, feature
lab and compiler research.
