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

///|
test "resolver backtracks through a locked package" {
  // b locks at 1.5.0 first (highest satisfying ^1.0.0), then a pins
  // b to exactly 1.0.0: the locked version is rejected and the
  // resolver falls back to b@1.0.0 instead of failing.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.0.0", [must_dep("b", "=1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("1.0.0", []),
    must_info("1.5.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("b", "^1.0.0"), must_dep("a", "^1.0.0")]),
  )
  assert_eq(locked_version(locked, "b"), "1.0.0")
  assert_eq(locked_version(locked, "a"), "1.0.0")
}

///|
test "resolver reports the first dead end when all branches fail" {
  // Every branch dies, but the first dead end (a pinning b to 1.0.0
  // while b was locked at 1.5.0) is the one reported, with the
  // alternative version that would have satisfied the merged range.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.0.0", [must_dep("b", "=1.0.0")]),
  ])
  reg = @depsolve.registry_add(reg, "b", [
    must_info("1.0.0", []),
    must_info("1.5.0", []),
    must_info("2.0.0", []),
  ])
  reg = @depsolve.registry_add(reg, "d", [
    must_info("1.0.0", [must_dep("b", "^2.0.0")]),
  ])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [
      must_dep("b", "^1.0.0"),
      must_dep("a", "^1.0.0"),
      must_dep("d", "^1.0.0"),
    ]),
  )
  assert_eq(c.name, "b")
  assert_eq(c.constraints.length(), 2)
  assert_eq(c.constraints[0].from, "root")
  assert_eq(c.constraints[1].from, "a@1.0.0")
  assert_eq(c.available.length(), 1)
  assert_eq(c.available[0].to_string(), "1.0.0")
  assert_true(
    @depsolve.conflict_text(c).contains("1 version(s) satisfy the merged range"),
  )
}

///|
test "lockfile text joins multiple lines" {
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
  assert_eq(@depsolve.lockfile_text(locked), "a@1.0.0\nb@1.0.0\nc@1.5.0")
}

///|
test "parse helpers reject bad input" {
  assert_true(@depsolve.parse_dependency("lib", "=>1.0.0") is Err(_))
  assert_true(@depsolve.version_info("1.02.3", []) is Err(_))
}

///|
test "review-wrong-lock: constraints node-semver rejects are parse errors, never locks" {
  // The December review repro: the old parser accepted `1.*.3` as
  // >=1.0.0 <2.0.0 and `1.x-alpha` / `x-alpha` as `*`, so the resolver
  // locked a version node-semver says satisfies nothing. These ranges
  // must now fail at parse time, before resolution ever runs.
  assert_true(@depsolve.parse_dependency("a", "1.*.3") is Err(_))
  assert_true(@depsolve.parse_dependency("a", "1.x-alpha") is Err(_))
  assert_true(@depsolve.parse_dependency("a", "x-alpha") is Err(_))
  assert_true(@depsolve.parse_dependency("a", "*.3") is Err(_))
  assert_true(@depsolve.parse_dependency("a", "1.2.3+build..x") is Err(_))
}

///|
test "review-wrong-lock: narrow prerelease interval resolves to its witness" {
  // `>1.2.3-alpha <1.2.3-alpha.1` admits exactly 1.2.3-alpha.0; the
  // old is_empty called it empty, which could hide a valid solution.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.2.3-alpha.0", []),
    must_info("1.2.3-alpha", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", ">1.2.3-alpha <1.2.3-alpha.1")]),
  )
  assert_eq(locked_version(locked, "a"), "1.2.3-alpha.0")
}

///|
test "review2-wrong-lock: the (L, L.0) gap interval locks nothing" {
  // `>1.2.3-alpha <1.2.3-alpha.0` matches no version at all -- the
  // old is_empty called it non-empty, so the solver went looking for
  // a witness that does not exist. It must report a conflict even
  // though both boundary versions are published.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.2.3-alpha", []),
    must_info("1.2.3-alpha.0", []),
    must_info("1.2.3", []),
  ])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", ">1.2.3-alpha <1.2.3-alpha.0")]),
  )
  assert_eq(c.name, "a")
  assert_eq(c.available.length(), 0)
}

///|
test "review2-wrong-lock: combined constraints merged to the gap stay empty" {
  // Two constraints that each admit versions, but whose intersection
  // is exactly the gap interval: 1.2.3-beta must NOT be locked -- it
  // satisfies the first constraint but not the second, and the merged
  // range admits nothing.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.2.3-beta", []),
    must_info("1.2.3", []),
  ])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [
      must_dep("a", ">=1.2.3-alpha <1.2.3"),
      must_dep("a", ">=1.0.0"),
    ]),
  )
  assert_eq(c.name, "a")
  assert_eq(c.available.length(), 0)
}

///|
test "review2-wrong-lock: the neighbouring non-gap interval still locks" {
  // `>1.2.3-alpha <1.2.3-alpha.0.0` admits 1.2.3-alpha.0 (and not
  // 1.2.3-beta, which is above the upper bound): the gap fix must not
  // turn live intervals empty.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.2.3-alpha.0", []),
    must_info("1.2.3-beta", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", ">1.2.3-alpha <1.2.3-alpha.0.0")]),
  )
  assert_eq(locked_version(locked, "a"), "1.2.3-alpha.0")
}

///|
test "review3-wrong-lock: ^1.2.3 >=2.0.0-alpha locks nothing" {
  // The reviewer's exact example: caret's upper bound is <2.0.0-0,
  // so with only a@2.0.0-alpha published the constraint is UNSAT.
  // The old <2.0.0 bound let 2.0.0-alpha in through the pre-release
  // admission rule, and verify_locked -- re-checking with the same
  // satisfies -- could not intercept it.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [must_info("2.0.0-alpha", [])])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.2.3 >=2.0.0-alpha")]),
  )
  assert_eq(c.name, "a")
  assert_eq(c.available.length(), 0)
  // Same split across two constraints (merged-range path).
  let c2 = conflict_or_abort(
    @depsolve.resolve(reg, [
      must_dep("a", "^1.2.3"),
      must_dep("a", ">=2.0.0-alpha"),
    ]),
  )
  assert_eq(c2.name, "a")
}

///|
test "review3-wrong-lock: operator-wildcard >* locks nothing, >=* locks" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.2.3", []),
    must_info("2.0.0", []),
  ])
  let c = conflict_or_abort(@depsolve.resolve(reg, [must_dep("a", ">*")]))
  assert_eq(c.name, "a")
  let c2 = conflict_or_abort(@depsolve.resolve(reg, [must_dep("a", "<*")]))
  assert_eq(c2.name, "a")
  let locked = solved_or_abort(@depsolve.resolve(reg, [must_dep("a", ">=*")]))
  assert_eq(locked_version(locked, "a"), "2.0.0")
}

///|
test "review3-wrong-lock: tilde, x-range and hyphen upper bounds use -0" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [must_info("1.3.0-alpha", [])])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "~1.2.3 >=1.3.0-alpha")]),
  )
  assert_eq(c.name, "a")
  let c2 = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "1.2.x >=1.3.0-alpha")]),
  )
  assert_eq(c2.name, "a")
  let mut reg2 = @depsolve.registry_new()
  reg2 = @depsolve.registry_add(reg2, "a", [must_info("2.4.0-alpha", [])])
  let c3 = conflict_or_abort(
    @depsolve.resolve(reg2, [
      must_dep("a", "1.2.3 - 2.3"),
      must_dep("a", ">=2.4.0-alpha"),
    ]),
  )
  assert_eq(c3.name, "a")
}

///|
test "review3-wrong-lock: just inside the caret bound still locks" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.9.9", []),
    must_info("2.0.0-alpha", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.2.3")]),
  )
  assert_eq(locked_version(locked, "a"), "1.9.9")
}

///|
test "round4-wrong-lock: * || =2.0.0-alpha must not lock the pre-release" {
  // node-semver parses `* || =2.0.0-alpha` as plain `*` (an ANY
  // branch absorbs the union), so with only a@2.0.0-alpha
  // published the constraint is UNSAT. The old parser kept both
  // branches and locked the pre-release.
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [must_info("2.0.0-alpha", [])])
  let c = conflict_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "* || =2.0.0-alpha")]),
  )
  assert_eq(c.name, "a")
  // With a release also published, the release locks instead.
  let mut reg2 = @depsolve.registry_new()
  reg2 = @depsolve.registry_add(reg2, "a", [
    must_info("2.0.0-alpha", []),
    must_info("1.0.0", []),
  ])
  let locked = solved_or_abort(
    @depsolve.resolve(reg2, [must_dep("a", "* || =2.0.0-alpha")]),
  )
  assert_eq(locked_version(locked, "a"), "1.0.0")
  // Without an ANY branch the pinned pre-release still locks.
  let locked2 = solved_or_abort(
    @depsolve.resolve(reg, [must_dep("a", "^1.0.0 || =2.0.0-alpha")]),
  )
  assert_eq(locked_version(locked2, "a"), "2.0.0-alpha")
}

///|
test "round4-legal-range: 1.x.x resolves like 1.x" {
  let mut reg = @depsolve.registry_new()
  reg = @depsolve.registry_add(reg, "a", [
    must_info("1.5.0", []),
    must_info("2.0.0", []),
  ])
  let locked = solved_or_abort(@depsolve.resolve(reg, [must_dep("a", "1.x.x")]))
  assert_eq(locked_version(locked, "a"), "1.5.0")
}
