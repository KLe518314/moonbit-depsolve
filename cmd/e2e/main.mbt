///|
/// End-to-end case for the suncoke/depsolve dependency resolver.
/// Run with `moon run cmd/e2e` from the project root.
///
/// The `moonbitlang/x` version list below is REAL published data:
/// fetched 2026-12-03 from the public mooncakes.io registry API
/// (`GET https://mooncakes.io/api/v0/manifest/moonbitlang/x`, raw
/// response saved as `examples/e2e-real/moonbitlang-x-manifest.json`):
/// 64 published versions, 0.1.0 through 0.5.10, none yanked, latest
/// 0.5.10. `suncoke/semver` 0.1.0 is this repo's own vendored package
/// (its one published version here). The demo package `tool` and its
/// dependency edges are demo-defined, NOT the real packages' edges —
/// the point of this case is to resolve against a real-world version
/// list, not to claim knowledge of x's real dependency graph.

///|
fn must_dep(name : String, range : String) -> @lib.Dependency {
  match @lib.parse_dependency(name, range) {
    Ok(d) => d
    Err(e) => abort("bad range \{range}: \{e}")
  }
}

///|
fn must_info(
  version : String,
  deps : Array[@lib.Dependency],
) -> @lib.VersionInfo {
  match @lib.version_info(version, deps) {
    Ok(v) => v
    Err(e) => abort("bad version \{version}: \{e}")
  }
}

///|
/// The end-to-end registry: the real moonbitlang/x version list, this
/// repo's own suncoke/semver 0.1.0, and the demo package `tool`.
fn e2e_registry() -> @lib.Registry {
  let mut reg = @lib.registry_new()
  reg = @lib.registry_add(reg, "moonbitlang/x", [
    must_info("0.1.0", []),
    must_info("0.2.0", []),
    must_info("0.3.0", []),
    must_info("0.3.1", []),
    must_info("0.3.2", []),
    must_info("0.4.2", []),
    must_info("0.4.3", []),
    must_info("0.4.4", []),
    must_info("0.4.5", []),
    must_info("0.4.6", []),
    must_info("0.4.7", []),
    must_info("0.4.8", []),
    must_info("0.4.9", []),
    must_info("0.4.10", []),
    must_info("0.4.11", []),
    must_info("0.4.12", []),
    must_info("0.4.13", []),
    must_info("0.4.14", []),
    must_info("0.4.15", []),
    must_info("0.4.16", []),
    must_info("0.4.17", []),
    must_info("0.4.18", []),
    must_info("0.4.19", []),
    must_info("0.4.20", []),
    must_info("0.4.21", []),
    must_info("0.4.22", []),
    must_info("0.4.23", []),
    must_info("0.4.24", []),
    must_info("0.4.25", []),
    must_info("0.4.26", []),
    must_info("0.4.27", []),
    must_info("0.4.28", []),
    must_info("0.4.29", []),
    must_info("0.4.30", []),
    must_info("0.4.31", []),
    must_info("0.4.32", []),
    must_info("0.4.33", []),
    must_info("0.4.34", []),
    must_info("0.4.35", []),
    must_info("0.4.36", []),
    must_info("0.4.37", []),
    must_info("0.4.38", []),
    must_info("0.4.40", []),
    must_info("0.4.41", []),
    must_info("0.4.42", []),
    must_info("0.4.43", []),
    must_info("0.4.44", []),
    must_info("0.4.45", []),
    must_info("0.4.46", []),
    must_info("0.4.47", []),
    must_info("0.4.48", []),
    must_info("0.4.49", []),
    must_info("0.4.50", []),
    must_info("0.5.0", []),
    must_info("0.5.1", []),
    must_info("0.5.2", []),
    must_info("0.5.3", []),
    must_info("0.5.4", []),
    must_info("0.5.5", []),
    must_info("0.5.6", []),
    must_info("0.5.7", []),
    must_info("0.5.8", []),
    must_info("0.5.9", []),
    must_info("0.5.10", []),
  ])
  reg = @lib.registry_add(reg, "suncoke/semver", [must_info("0.1.0", [])])
  // Demo package: 1.0.0 pins the old x line, 1.1.0 follows the new one.
  reg = @lib.registry_add(reg, "tool", [
    must_info("1.0.0", [must_dep("moonbitlang/x", "^0.3.0")]),
    must_info("1.1.0", [must_dep("moonbitlang/x", "^0.4.0")]),
  ])
  reg
}

///|
/// Print the registry: every package with its published versions.
/// `scripts/check_e2e.py` parses this dump and compares the
/// moonbitlang/x list against the saved mooncakes.io manifest.
fn dump_registry(reg : @lib.Registry) -> Unit {
  println("== registry dump ==")
  for name in ["moonbitlang/x", "suncoke/semver", "tool"] {
    let mut line = name + ":"
    for info in @lib.registry_versions(reg, name) {
      line += " " + info.version.to_string()
      for d in info.deps {
        line += " [" + d.name + " " + d.range.to_string() + "]"
      }
      line += ","
    }
    println(line)
  }
  println("")
}

///|
fn show(
  title : String,
  reg : @lib.Registry,
  root : Array[@lib.Dependency],
) -> Unit {
  println("== \{title} ==")
  match @lib.resolve(reg, root) {
    Solved(locked) => {
      println("resolved:")
      println(@lib.lockfile_text(locked))
    }
    Conflict(c) => println(@lib.conflict_text(c))
  }
  println("")
}

///|
fn main {
  println("suncoke/depsolve e2e — real registry version list")
  println(
    "source: mooncakes.io API, moonbitlang/x, 64 versions " +
    "(0.1.0..0.5.10), fetched 2026-12-03",
  )
  println("")
  let reg = e2e_registry()
  dump_registry(reg)
  // E1: highest 0.4.x among the real 64 published versions.
  show("E1. moonbitlang/x ^0.4.0", reg, [must_dep("moonbitlang/x", "^0.4.0")])
  // E2: highest 0.5.x — the real latest release.
  show("E2. moonbitlang/x ^0.5.0", reg, [must_dep("moonbitlang/x", "^0.5.0")])
  // E3: two roots at once; the lockfile below is saved verbatim as
  // examples/e2e-real/lockfile.txt by demo.sh.
  println("-- lockfile (scenario E3) --")
  match
    @lib.resolve(reg, [
      must_dep("moonbitlang/x", "^0.4.0"),
      must_dep("suncoke/semver", "^0.1.0"),
    ]) {
    Solved(locked) => println(@lib.lockfile_text(locked))
    Conflict(c) => println(@lib.conflict_text(c))
  }
  println("-- end lockfile --")
  println("")
  // E4: tool@1.0.0 pins x to the 0.3 line while the root wants the
  // 0.4 line — the report names both constraints and their sources.
  show("E4. tool =1.0.0 + moonbitlang/x ^0.4.0 (conflict)", reg, [
    must_dep("tool", "=1.0.0"),
    must_dep("moonbitlang/x", "^0.4.0"),
  ])
  // E5: the newest tool follows the 0.4 line, so everything agrees.
  show("E5. tool ^1.0.0 + moonbitlang/x ^0.4.0", reg, [
    must_dep("tool", "^1.0.0"),
    must_dep("moonbitlang/x", "^0.4.0"),
  ])
}
