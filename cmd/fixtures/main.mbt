///|
/// Fixture runner for the suncoke/depsolve dependency resolver.
/// Run with `moon run cmd/fixtures` from the project root.
///
/// The registry below mirrors `fixtures/registry.json` 1:1 (same package
/// names, versions, and dependency edges). `scripts/check_fixtures.py`
/// verifies the mirror by comparing that JSON against the registry dump
/// this program prints, so the JSON stays the single source of truth
/// and the output stays reproducible. The fixture data is a sample in
/// the shape of a public registry index (mooncakes.io manifest shape);
/// the package names are fictional demo names.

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
/// The fixture registry, mirroring fixtures/registry.json.
fn fixture_registry() -> @lib.Registry {
  let mut reg = @lib.registry_new()
  reg = @lib.registry_add(reg, "http", [
    must_info("1.0.0", []),
    must_info("1.1.0", [must_dep("tls", "^1.0.0")]),
    must_info("1.2.0-beta.1", [must_dep("tls", "^1.0.0")]),
    must_info("2.0.0", [must_dep("tls", "^2.0.0"), must_dep("log", "^0.2.0")]),
  ])
  reg = @lib.registry_add(reg, "tls", [
    must_info("1.0.0", []),
    must_info("1.0.5", []),
    must_info("1.1.0", []),
    must_info("2.0.0", []),
  ])
  reg = @lib.registry_add(reg, "json", [
    must_info("0.9.0", []),
    must_info("1.0.0", []),
    must_info("1.0.1", []),
    must_info("1.1.0-beta.2", []),
    must_info("1.1.0", []),
  ])
  reg = @lib.registry_add(reg, "log", [
    must_info("0.1.0", []),
    must_info("0.2.0", []),
  ])
  reg
}

///|
/// Print every package with its published versions and dependency
/// edges, in registry order. `scripts/check_fixtures.py` parses this
/// dump and compares it against fixtures/registry.json.
fn dump_registry(reg : @lib.Registry) -> Unit {
  println("== registry dump (mirrors fixtures/registry.json) ==")
  for name in ["http", "tls", "json", "log"] {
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
  println("suncoke/depsolve fixtures — public-registry-style sample")
  println("source: fixtures/registry.json (4 packages, 15 versions)")
  println("")
  let reg = fixture_registry()
  dump_registry(reg)
  // F1: highest satisfying release wins; the 1.2.0-beta.1 pre-release
  // is not admitted by ^1.0.0.
  show("F1. http ^1.0.0", reg, [must_dep("http", "^1.0.0")])
  // F2: a release is preferred over its own pre-release.
  show("F2. json ^1.0.0", reg, [must_dep("json", "^1.0.0")])
  // F3: an exact pre-release pin resolves to that pre-release.
  show("F3. json =1.1.0-beta.2", reg, [must_dep("json", "=1.1.0-beta.2")])
  // F4: http@2.0.0 needs log ^0.2.0 while the root needs log ^0.1.0;
  // the report names both constraints and their sources.
  show("F4. http ^2.0.0 + log ^0.1.0 (conflict)", reg, [
    must_dep("http", "^2.0.0"),
    must_dep("log", "^0.1.0"),
  ])
}
