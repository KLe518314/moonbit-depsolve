// Blackbox tests: exercise the public API of @semver only.

///|
fn must_parse(s : String) -> @semver.Version {
  match @semver.parse(s) {
    Ok(v) => v
    Err(e) => abort("parse(\{s}) unexpectedly failed: \{e}")
  }
}

///|
fn must_check(version : String, range : String) -> Bool {
  match @semver.check(version, range) {
    Ok(b) => b
    Err(e) => abort("check(\{version}, \{range}) failed: \{e}")
  }
}

///|
test "parse plain release and roundtrip" {
  let v = must_parse("1.2.3")
  assert_eq(v.major, 1)
  assert_eq(v.minor, 2)
  assert_eq(v.patch, 3)
  assert_true(!v.is_prerelease())
  assert_eq(v.to_string(), "1.2.3")
}

///|
test "parse pre-release and build metadata" {
  let v = must_parse("1.0.0-rc.1+build.5")
  assert_true(v.is_prerelease())
  assert_eq(v.prerelease, ["rc", "1"])
  assert_eq(v.build, ["build", "5"])
  assert_eq(v.to_string(), "1.0.0-rc.1+build.5")
}

///|
test "parse rejects invalid versions" {
  let invalid = [
    "", "1.2", "1.2.3.4", "V1.2.3", "vv1.2.3", "1.02.3", "01.2.3", "1.2.x", "1.2.3-",
    "1.2.3-01", "1.2.3-alpha..1", "1.2.3+", "1.2.3-alpha_1", "a.b.c",
  ]
  for s in invalid {
    match @semver.parse(s) {
      Ok(v) => abort("parse(\{s}) should fail but gave \{v.to_string()}")
      Err(_) => ()
    }
  }
}

///|
test "parse accepts one leading lowercase v (node-semver)" {
  // node-semver's valid() strips a single leading `v`; `V` and `vv`
  // stay invalid (see the test above).
  let v = must_parse("v1.2.3")
  assert_eq(v.to_string(), "1.2.3")
  assert_eq(must_parse("v1.2.3-alpha").to_string(), "1.2.3-alpha")
}

///|
test "precedence chain from semver.org item 11" {
  // 1.0.0-alpha < 1.0.0-alpha.1 < 1.0.0-alpha.beta < 1.0.0-beta
  //   < 1.0.0-beta.2 < 1.0.0-beta.11 < 1.0.0-rc.1 < 1.0.0
  let chain = [
    "1.0.0-alpha", "1.0.0-alpha.1", "1.0.0-alpha.beta", "1.0.0-beta", "1.0.0-beta.2",
    "1.0.0-beta.11", "1.0.0-rc.1", "1.0.0",
  ]
  for i in 0..<(chain.length() - 1) {
    let a = must_parse(chain[i])
    let b = must_parse(chain[i + 1])
    assert_true(@semver.compare(a, b) < 0)
    assert_true(b.gt(a))
    assert_true(a.lt(b))
  }
}

///|
test "precedence compares core numerically, build ignored" {
  assert_true(@semver.compare(must_parse("1.10.0"), must_parse("1.9.9")) > 0)
  assert_true(@semver.compare(must_parse("2.0.0"), must_parse("10.0.0")) < 0)
  let a = must_parse("1.0.0+build.1")
  let b = must_parse("1.0.0+build.2")
  assert_eq(@semver.compare(a, b), 0)
  assert_true(a != b) // build metadata still distinguishes the values
}

///|
test "caret ranges" {
  assert_true(must_check("1.2.3", "^1.2.0"))
  assert_true(must_check("1.9.9", "^1.2.0"))
  assert_true(!must_check("2.0.0", "^1.2.0"))
  assert_true(!must_check("1.2.0", "^1.2.3"))
  assert_true(must_check("0.2.4", "^0.2.3"))
  assert_true(!must_check("0.3.0", "^0.2.3"))
  assert_true(must_check("0.0.3", "^0.0.3"))
  assert_true(!must_check("0.0.4", "^0.0.3"))
  assert_true(must_check("1.5.0", "^1"))
  assert_true(!must_check("2.0.0", "^1"))
}

///|
test "tilde ranges" {
  assert_true(must_check("1.2.9", "~1.2.3"))
  assert_true(!must_check("1.3.0", "~1.2.3"))
  assert_true(must_check("1.2.0", "~1.2"))
  assert_true(!must_check("1.3.0", "~1.2"))
  assert_true(must_check("1.9.0", "~1"))
  assert_true(!must_check("2.0.0", "~1"))
}

///|
test "wildcards and partial versions" {
  assert_true(must_check("1.2.7", "1.2.x"))
  assert_true(!must_check("1.3.0", "1.2.x"))
  assert_true(must_check("1.8.0", "1.x"))
  assert_true(!must_check("2.0.0", "1.x"))
  assert_true(must_check("5.6.7", "*"))
  assert_true(must_check("1.2.3", "1.2"))
  assert_true(!must_check("1.3.0", "1.2"))
  assert_true(must_check("1.2.3", "=1.2.3"))
  assert_true(!must_check("1.2.4", "=1.2.3"))
}

///|
test "comparison operators and AND sets" {
  assert_true(must_check("1.5.0", ">=1.0.0 <2.0.0"))
  assert_true(!must_check("2.0.0", ">=1.0.0 <2.0.0"))
  assert_true(!must_check("0.9.0", ">=1.0.0 <2.0.0"))
  assert_true(must_check("1.3.0", ">1.2"))
  assert_true(!must_check("1.2.9", ">1.2"))
  assert_true(must_check("1.2.9", "<=1.2"))
  assert_true(!must_check("1.3.0", "<=1.2"))
}

///|
test "hyphen ranges" {
  assert_true(must_check("1.2.3", "1.2.3 - 2.3.4"))
  assert_true(must_check("2.3.4", "1.2.3 - 2.3.4"))
  assert_true(!must_check("2.3.5", "1.2.3 - 2.3.4"))
  assert_true(!must_check("1.2.2", "1.2.3 - 2.3.4"))
  assert_true(must_check("2.3.9", "1.2 - 2.3"))
  assert_true(!must_check("2.4.0", "1.2 - 2.3"))
}

///|
test "union ranges" {
  assert_true(must_check("1.5.0", "^1.0.0 || ^2.0.0"))
  assert_true(must_check("2.5.0", "^1.0.0 || ^2.0.0"))
  assert_true(!must_check("3.0.0", "^1.0.0 || ^2.0.0"))
  assert_true(!must_check("0.9.0", "^1.0.0 || ^2.0.0"))
}

///|
test "pre-release admission rule (node-semver)" {
  // A bare release range does not admit pre-releases.
  assert_true(!must_check("1.2.3-beta", "^1.2.0"))
  assert_true(!must_check("1.2.3-beta", "*"))
  // A comparator naming a pre-release of the same tuple admits it.
  assert_true(must_check("1.2.3-beta", ">=1.2.3-alpha"))
  assert_true(must_check("1.2.3-rc.1", "1.2.3-rc.1"))
  // ...but not pre-releases of a different tuple.
  assert_true(!must_check("1.2.4-beta", ">=1.2.3-alpha"))
  assert_true(must_check("1.2.3-beta", "^1.2.3-alpha"))
}

///|
test "max_satisfying picks highest matching release" {
  let versions = [
    must_parse("1.2.3"),
    must_parse("1.4.0"),
    must_parse("1.5.0-beta"),
    must_parse("2.0.0"),
  ]
  let range = match @semver.Range::parse("^1.0.0") {
    Ok(r) => r
    Err(e) => abort("range parse failed: \{e}")
  }
  match @semver.max_satisfying(versions, range) {
    Some(v) => assert_eq(v.to_string(), "1.4.0")
    None => abort("expected a satisfying version")
  }
  let none_range = match @semver.Range::parse("^3.0.0") {
    Ok(r) => r
    Err(e) => abort("range parse failed: \{e}")
  }
  assert_true(@semver.max_satisfying(versions, none_range) is None)
}

///|
test "invalid ranges are rejected" {
  for r in ["^", ">=", "1.2.3.4", "1.2.3 - ", "=>1.0.0"] {
    match @semver.Range::parse(r) {
      Ok(_) => abort("range \{r} should not parse")
      Err(_) => ()
    }
  }
}

///|
test "parse accepts boundary versions and trims whitespace" {
  // Leading/trailing whitespace is trimmed before parsing.
  assert_eq(must_parse("  1.2.3  ").to_string(), "1.2.3")
  // Zero versions, a single zero pre-release identifier, and leading
  // zeroes in build metadata (allowed by SemVer item 10) are all valid.
  assert_eq(must_parse("0.0.0").to_string(), "0.0.0")
  assert_eq(must_parse("1.0.0-0").to_string(), "1.0.0-0")
  assert_eq(must_parse("1.0.0+001").to_string(), "1.0.0+001")
  assert_eq(must_parse("1.0.0-alpha.0").to_string(), "1.0.0-alpha.0")
  assert_eq(must_parse("1.0.0-x-y-z").to_string(), "1.0.0-x-y-z")
  // Overflowing core numbers and leading zeroes where the spec forbids
  // them are rejected.
  for s in ["9999999999.0.0", "1.0.0-alpha.01", "1.0.0-00", "1.0.0+"] {
    match @semver.parse(s) {
      Ok(v) => abort("parse(\{s}) should fail but gave \{v.to_string()}")
      Err(_) => ()
    }
  }
}

///|
test "range edge cases: empty range, star-less-than, partial hyphen" {
  // An empty range matches any release but admits no pre-release.
  assert_true(must_check("1.2.3", ""))
  assert_true(!must_check("1.2.3-beta", ""))
  // `<*` matches nothing, not even 0.0.0-0.
  assert_true(!must_check("0.0.0", "<*"))
  assert_true(!must_check("0.0.0-0", "<*"))
  // Hyphen ranges with partial bounds.
  assert_true(must_check("1.5.0", "1.2.x - 2.3.x"))
  assert_true(!must_check("2.4.0", "1.2.x - 2.3.x"))
  assert_true(!must_check("1.1.9", "1.2.x - 2.3.x"))
  // A caret with a pre-release lower bound admits same-tuple
  // pre-releases, but the admission rule still blocks other tuples.
  assert_true(must_check("0.0.3-rc.1", "^0.0.3-beta"))
  assert_true(!must_check("0.0.4-beta", "^0.0.3-beta"))
  // A release above a pre-release lower bound satisfies a tilde range.
  assert_true(must_check("1.2.3", "~1.2.3-beta"))
}

///|
test "range renders back to a canonical string" {
  let cases = [
    ("^1.2.0", ">=1.2.0 <2.0.0-0"),
    ("~1.2.3", ">=1.2.3 <1.3.0-0"),
    ("1.2.x", ">=1.2.0 <1.3.0-0"),
    (">=1.0.0 <2.0.0", ">=1.0.0 <2.0.0"),
    ("1.2.3 - 2.3.4", ">=1.2.3 <=2.3.4"),
    ("^1.0.0 || ^2.0.0", ">=1.0.0 <2.0.0-0 || >=2.0.0 <3.0.0-0"),
    ("*", "*"),
  ]
  for i in 0..<cases.length() {
    let (input, expected) = cases[i]
    let r = match @semver.Range::parse(input) {
      Ok(r) => r
      Err(e) => abort("range parse(\{input}) failed: \{e}")
    }
    assert_eq(r.to_string(), expected)
    // The rendered form parses back to an equal range.
    let r2 = match @semver.Range::parse(r.to_string()) {
      Ok(r2) => r2
      Err(e) => abort("re-parse of '\{r.to_string()}' failed: \{e}")
    }
    assert_eq(r, r2)
  }
}

///|
fn must_range(s : String) -> @semver.Range {
  match @semver.Range::parse(s) {
    Ok(r) => r
    Err(e) => abort("range parse(\{s}) failed: \{e}")
  }
}

///|
test "range union" {
  let u = must_range("^1.0.0").union(must_range("^2.0.0"))
  assert_true(u.satisfies(must_parse("1.5.0")))
  assert_true(u.satisfies(must_parse("2.5.0")))
  assert_true(!u.satisfies(must_parse("3.0.0")))
  assert_true(!u.satisfies(must_parse("0.9.0")))
  assert_eq(u.to_string(), ">=1.0.0 <2.0.0-0 || >=2.0.0 <3.0.0-0")
}

///|
test "range intersect" {
  let i = must_range("^1.2.0").intersect(must_range(">=1.5.0 <2.0.0"))
  assert_true(i.satisfies(must_parse("1.5.0")))
  assert_true(i.satisfies(must_parse("1.9.9")))
  assert_true(!i.satisfies(must_parse("1.2.0")))
  assert_true(!i.satisfies(must_parse("2.0.0")))
  // 0.2.0 renders the merged interval, not the concatenated
  // comparators the 0.1.0 implementation used to keep.
  assert_eq(i.to_string(), ">=1.5.0 <2.0.0")
}

///|
test "range intersect of disjoint ranges is empty" {
  let i = must_range("^1.0.0").intersect(must_range("^2.0.0"))
  assert_true(!i.satisfies(must_parse("1.5.0")))
  assert_true(!i.satisfies(must_parse("2.5.0")))
  assert_true(!i.satisfies(must_parse("1.0.0")))
  assert_true(!i.satisfies(must_parse("2.0.0")))
}

///|
test "range intersect preserves pre-release admission" {
  // "^1.2.0" admits no pre-release, so the intersection admits none
  // of the 1.2.3 pre-releases either — only the release itself.
  let i = must_range(">=1.2.3-alpha").intersect(must_range("^1.2.0"))
  assert_true(i.satisfies(must_parse("1.2.3")))
  assert_true(!i.satisfies(must_parse("1.2.3-beta")))
  assert_true(!i.satisfies(must_parse("1.2.3-alpha")))
  // When BOTH sides name the same pre-release tuple, it stays admitted.
  let j = must_range(">=1.2.3-alpha").intersect(must_range(">=1.2.3-alpha"))
  assert_true(j.satisfies(must_parse("1.2.3-beta")))
  // "*" admits no pre-release either.
  let k = must_range("*").intersect(must_range(">=1.2.3-alpha"))
  assert_true(k.satisfies(must_parse("1.2.3")))
  assert_true(!k.satisfies(must_parse("1.2.3-beta")))
}

///|
test "range intersect with hyphen ranges" {
  let i = must_range("1.2.3 - 2.3.4").intersect(must_range("^2.0.0"))
  assert_true(i.satisfies(must_parse("2.3.4")))
  assert_true(!i.satisfies(must_parse("2.3.5")))
  assert_true(!i.satisfies(must_parse("1.5.0")))
}

///|
test "range is_empty" {
  assert_true(!must_range("^1.0.0").is_empty())
  assert_true(!must_range("*").is_empty())
  assert_true(!must_range("").is_empty())
  assert_true(must_range(">=2.0.0 <1.0.0").is_empty())
  assert_true(must_range(">=1.0.0 <1.0.0").is_empty())
  assert_true(must_range(">1.2.3 <1.2.3").is_empty())
  assert_true(must_range("<0.0.0").is_empty())
  assert_true(must_range("<*").is_empty())
  // A single point is satisfiable; an empty point is not.
  assert_true(!must_range("1.2.3 - 1.2.3").is_empty())
  assert_true(!must_range("=1.2.3-alpha").is_empty())
  // Pre-release-only intervals: witnesses exist between the bounds.
  assert_true(!must_range(">=1.2.3-alpha <1.2.3").is_empty())
  assert_true(must_range(">1.2.3-alpha <1.2.3-alpha").is_empty())
  // Two different pinned versions can never both hold.
  let pinned = must_range("=1.2.3-alpha").intersect(must_range("=1.2.3-beta"))
  assert_true(pinned.is_empty())
  // is_empty composes with intersect.
  assert_true(must_range("^1.0.0").intersect(must_range("^2.0.0")).is_empty())
  assert_true(!must_range("^1.0.0").intersect(must_range("^1.5.0")).is_empty())
}

///|
test "range intersect rewrites a strict greater-than pre-release bound" {
  // ">1.2.3-alpha" intersected with a range that admits no
  // pre-release becomes ">=1.2.3": the release stays in, the
  // pre-releases stay out.
  let i = must_range(">1.2.3-alpha").intersect(must_range("^1.0.0"))
  assert_true(i.satisfies(must_parse("1.2.3")))
  assert_true(!i.satisfies(must_parse("1.2.3-beta")))
  assert_true(!i.satisfies(must_parse("1.2.3-alpha")))
}

///|
test "range intersect of a pinned pre-release with a release-only range is empty" {
  let i = must_range("=1.2.3-alpha").intersect(must_range("^1.0.0"))
  assert_true(i.is_empty())
  // 0.2.0 renders a disjoint intersection as the canonical empty
  // range, not the contradictory merged set 0.1.0 used to keep.
  assert_eq(i.to_string(), "<0.0.0-0")
}

///|
test "round7- big numeric identifiers order exactly (SemVer 11.4.1)" {
  // Pairs that collapse to one IEEE-754 double must still order
  // by exact integer value.
  assert_true(
    @semver.compare(
      must_parse("1.0.0-rc.9007199254740992"),
      must_parse("1.0.0-rc.9007199254740993"),
    ) <
    0,
  )
  assert_true(
    @semver.compare(
      must_parse("1.0.0-rc.99999999999999999999"),
      must_parse("1.0.0-rc.100000000000000000000"),
    ) <
    0,
  )
  assert_true(
    !must_parse("1.0.0-rc.9007199254740992").eq(
      must_parse("1.0.0-rc.9007199254740993"),
    ),
  )
  // Sorting follows the exact order, not double equality.
  let sorted = @semver.Version::sort([
    must_parse("1.0.0-rc.100000000000000000000"),
    must_parse("1.0.0-rc.9007199254740993"),
    must_parse("1.0.0-rc.99999999999999999999"),
    must_parse("1.0.0-rc.9007199254740992"),
  ])
  assert_eq(sorted[0].to_string(), "1.0.0-rc.9007199254740992")
  assert_eq(sorted[1].to_string(), "1.0.0-rc.9007199254740993")
  assert_eq(sorted[2].to_string(), "1.0.0-rc.99999999999999999999")
  assert_eq(sorted[3].to_string(), "1.0.0-rc.100000000000000000000")
  // Range satisfaction uses the same exact comparison at the
  // boundary: the smaller identifier does not meet a lower bound
  // set at the larger one, and vice versa.
  assert_true(
    !must_check("1.0.0-rc.9007199254740992", ">=1.0.0-rc.9007199254740993"),
  )
  assert_true(
    must_check("1.0.0-rc.9007199254740993", ">=1.0.0-rc.9007199254740993"),
  )
  assert_true(
    must_check(
      "1.0.0-rc.99999999999999999999", "<1.0.0-rc.100000000000000000000",
    ),
  )
  assert_true(
    !must_check(
      "1.0.0-rc.100000000000000000000", "<1.0.0-rc.100000000000000000000",
    ),
  )
}
