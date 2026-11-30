///|
/// Blackbox tests for the resolver. The registry is built in code
/// (association lists), so every scenario is fully deterministic.

///|
fn must_dep(name : String, range : String) -> @depsolve.Dependency {
  match @depsolve.parse_dependency(name, range) {
    Ok(d) => d
    Err(e) => abort("dep parse failed: \{e}")
  }
}

///|
fn must_info(
  version : String,
  deps : Array[@depsolve.Dependency],
) -> @depsolve.VersionInfo {
  match @depsolve.version_info(version, deps) {
    Ok(v) => v
    Err(e) => abort("version parse failed: \{e}")
  }
}

///|
fn locked_version(locked : Array[@depsolve.Locked], name : String) -> String {
  for l in locked {
    if l.name == name {
      return l.version.to_string()
    }
  }
  abort("package \{name} not locked")
}

///|
fn solved_or_abort(r : @depsolve.ResolveResult) -> Array[@depsolve.Locked] {
  match r {
    Solved(locked) => locked
    Conflict(c) =>
      abort("expected a solution, got conflict: " + @depsolve.conflict_text(c))
  }
}

///|
fn conflict_or_abort(r : @depsolve.ResolveResult) -> @depsolve.Conflict {
  match r {
    Solved(_) => abort("expected a conflict, got a solution")
    Conflict(c) => c
  }
}

///|
test "resolver picks the highest satisfying version" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("1.0.0", []),
    must_info("1.2.0", []),
    must_info("2.0.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("lib", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "lib"), "1.2.0")
}

///|
test "resolver resolves a compatible diamond" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.0.0", [must_dep("c", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("1.0.0", [must_dep("c", "^1.2.0")]),
  ])
  reg = @depsolve.registry_add(reg, "c", [
    must_info("1.0.0", []),
    must_info("1.2.0", []),
    must_info("1.5.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.0.0"), must_dep("b", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "a"), "1.0.0")
  assert_eq(locked_version(locked, "b"), "1.0.0")
  assert_eq(locked_version(locked, "c"), "1.5.0")
}

///|
test "resolver backtracks when the highest version dead-ends" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.1.0", [must_dep("b", "^2.0.0")]),
    must_info("1.0.0", [must_dep("b", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [must_info("1.0.0", [])])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "a"), "1.0.0")
  assert_eq(locked_version(locked, "b"), "1.0.0")
}

///|
test "resolver reports a direct conflict with both sources" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("1.0.0", []),
    must_info("2.0.0", []),
  ])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [
      must_dep("lib", "^1.0.0"),
      must_dep("lib", "^2.0.0"),
    ]),
  )
  assert_eq(c.name, "lib")
  assert_eq(c.constraints.length(), 2)
  assert_eq(c.available.length(), 0)
  let text = @depsolve.conflict_text(c)
  assert_true(text.contains("cannot resolve lib"))
}

///|
test "resolver reports a diamond conflict with the introducing packages" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.0.0", [must_dep("c", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("1.0.0", [must_dep("c", "^2.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "c", [
    must_info("1.0.0", []),
    must_info("2.0.0", []),
  ])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.0.0"), must_dep("b", "^1.0.0")]),
  )
  assert_eq(c.name, "c")
  assert_eq(c.constraints.length(), 2)
  assert_true(
    c.constraints[0].from == "a@1.0.0" || c.constraints[1].from == "a@1.0.0",
  )
  assert_true(
    c.constraints[0].from == "b@1.0.0" || c.constraints[1].from == "b@1.0.0",
  )
}

///|
test "resolver reports a missing package" {
  let reg = @depsolve.registry_new()
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("ghost", "^1.0.0")]),
  )
  assert_eq(c.name, "ghost")
  assert_eq(c.constraints.length(), 1)
  assert_eq(c.constraints[0].from, "root")
}

///|
test "lockfile text renders name at version lines" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [must_info("1.2.0", [])])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("lib", "^1.0.0")]),
  )
  assert_eq(@depsolve.lockfile_text(locked), "lib@1.2.0")
}

///|
test "resolver handles a dependency cycle" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.0.0", [must_dep("b", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("1.0.0", [must_dep("a", "^1.0.0")]),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "a"), "1.0.0")
  assert_eq(locked_version(locked, "b"), "1.0.0")
}

///|
test "resolver backtracks two levels down" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("2.0.0", [must_dep("b", "^2.0.0")]),
    must_info("1.0.0", [must_dep("b", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("2.0.0", [must_dep("c", "^2.0.0")]),
    must_info("1.0.0", [must_dep("c", "^1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "c", [must_info("1.0.0", [])])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", ">=1.0.0")]),
  )
  assert_eq(locked_version(locked, "a"), "1.0.0")
  assert_eq(locked_version(locked, "b"), "1.0.0")
  assert_eq(locked_version(locked, "c"), "1.0.0")
}

///|
test "resolver prefers releases over pre-releases" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("1.2.3-alpha", []),
    must_info("1.2.3-beta", []),
    must_info("1.2.3", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("lib", ">=1.2.3-alpha")]),
  )
  assert_eq(locked_version(locked, "lib"), "1.2.3")
}

///|
test "resolver can lock an exact pre-release" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("1.2.3-beta", []),
    must_info("1.2.3", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("lib", "=1.2.3-beta")]),
  )
  assert_eq(locked_version(locked, "lib"), "1.2.3-beta")
}

///|
test "resolver merges duplicate root constraints" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("1.0.0", []),
    must_info("1.2.0", []),
    must_info("1.5.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [
      must_dep("lib", "^1.0.0"),
      must_dep("lib", ">=1.2.0"),
    ]),
  )
  assert_eq(locked_version(locked, "lib"), "1.5.0")
}

///|
test "registry entries are tried highest-first regardless of insertion order" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [
    must_info("2.0.0", []),
    must_info("1.0.0", []),
    must_info("1.2.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("lib", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "lib"), "1.2.0")
}

///|
test "registry_add replaces an existing entry" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "lib", [must_info("1.0.0", [])])
  reg = @depsolve.registry_add(reg, "lib", [must_info("2.0.0", [])])
  let locked = solved_or_abort(@depsolve.resolve(reg, [must_dep("lib", "*")]))
  assert_eq(locked_version(locked, "lib"), "2.0.0")
}
