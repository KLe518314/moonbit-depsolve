///|
/// CLI demo for the suncoke/depsolve dependency resolver.
/// Run with `moon run cmd/main` from the project root.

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
  println("suncoke/depsolve 0.1.0 — MoonBit dependency resolver")
  println("")
  // Scenario 1: a clean resolve — highest satisfying versions win.
  let mut reg1 = @lib.registry_new()
  reg1 = @lib.registry_add(reg1, "lib", [
    must_info("1.0.0", []),
    must_info("1.2.0", []),
    must_info("2.0.0", []),
  ])
  reg1 = @lib.registry_add(reg1, "util", [
    must_info("2.3.0", []),
    must_info("2.3.5", []),
    must_info("2.4.0", []),
  ])
  show("1. clean resolve", reg1, [
    must_dep("lib", "^1.0.0"),
    must_dep("util", "~2.3.0"),
  ])
  // Scenario 2: a diamond — two packages share a dependency with
  // compatible ranges, so the shared package resolves once, at the
  // highest version both allow.
  let mut reg2 = @lib.registry_new()
  reg2 = @lib.registry_add(reg2, "a", [
    must_info("1.0.0", [must_dep("c", "^1.0.0")]),
  ])
  reg2 = @lib.registry_add(reg2, "b", [
    must_info("1.0.0", [must_dep("c", "^1.2.0")]),
  ])
  reg2 = @lib.registry_add(reg2, "c", [
    must_info("1.0.0", []),
    must_info("1.2.0", []),
    must_info("1.5.0", []),
  ])
  show("2. diamond, compatible", reg2, [
    must_dep("a", "^1.0.0"),
    must_dep("b", "^1.0.0"),
  ])
  // Scenario 3: a conflict — the two sides demand incompatible ranges
  // of the same package, and the report names both sources.
  let mut reg3 = @lib.registry_new()
  reg3 = @lib.registry_add(reg3, "a", [
    must_info("1.0.0", [must_dep("c", "^1.0.0")]),
  ])
  reg3 = @lib.registry_add(reg3, "b", [
    must_info("1.0.0", [must_dep("c", "^2.0.0")]),
  ])
  reg3 = @lib.registry_add(reg3, "c", [
    must_info("1.0.0", []),
    must_info("2.0.0", []),
  ])
  show("3. diamond, conflict", reg3, [
    must_dep("a", "^1.0.0"),
    must_dep("b", "^1.0.0"),
  ])
}
