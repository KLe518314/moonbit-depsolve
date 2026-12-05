///|
/// Whitebox tests for the resolver internals.

///|
fn wb_range(s : String) -> @semver.Range {
  match @semver.Range::parse(s) {
    Ok(r) => r
    Err(e) => abort("range parse(\{s}) failed: \{e}")
  }
}

///|
fn wb_version(s : String) -> @semver.Version {
  match @semver.parse(s) {
    Ok(v) => v
    Err(e) => abort("version parse(\{s}) failed: \{e}")
  }
}

///|
test "merged_range intersects every imposed range" {
  let imposed = [
    Imposed::{ name: "lib", range: wb_range("^1.0.0"), from: "root", },
    Imposed::{ name: "lib", range: wb_range(">=1.2.0"), from: "root", },
  ]
  let merged = merged_range(imposed)
  assert_true(merged.satisfies(wb_version("1.5.0")))
  assert_true(!merged.satisfies(wb_version("1.0.0")))
}

///|
test "pick_unassigned returns the first unconstrained package" {
  let imposed = [
    Imposed::{ name: "a", range: wb_range("^1.0.0"), from: "root", },
    Imposed::{ name: "b", range: wb_range("^1.0.0"), from: "root", },
  ]
  assert_eq(pick_unassigned(imposed, []), Some("a"))
  let assigned = [Locked::{ name: "a", version: wb_version("1.0.0"), }]
  assert_eq(pick_unassigned(imposed, assigned), Some("b"))
  let both = [
    Locked::{ name: "a", version: wb_version("1.0.0"), },
    Locked::{ name: "b", version: wb_version("1.0.0"), },
  ]
  assert_eq(pick_unassigned(imposed, both), None)
}

///|
test "check_assigned catches a locked version outside its merged range" {
  let reg = registry_new()
  let imposed = [
    Imposed::{ name: "lib", range: wb_range("^2.0.0"), from: "root", },
  ]
  let assigned = [Locked::{ name: "lib", version: wb_version("1.0.0"), }]
  match check_assigned(reg, imposed, assigned) {
    Some(c) => assert_eq(c.name, "lib")
    None => abort("check_assigned should have failed")
  }
  let ok_imposed = [
    Imposed::{ name: "lib", range: wb_range("^1.0.0"), from: "root", },
  ]
  assert_true(check_assigned(reg, ok_imposed, assigned) is None)
}

///|
test "sort_desc orders by precedence, highest first" {
  let infos = [
    VersionInfo::{ version: wb_version("1.0.0"), deps: [], },
    VersionInfo::{ version: wb_version("2.0.0"), deps: [], },
    VersionInfo::{ version: wb_version("1.2.0"), deps: [], },
  ]
  let sorted = sort_desc(infos)
  assert_eq(sorted[0].version.to_string(), "2.0.0")
  assert_eq(sorted[1].version.to_string(), "1.2.0")
  assert_eq(sorted[2].version.to_string(), "1.0.0")
}

///|
test "verify_locked catches a locked version outside an original constraint" {
  // Final guard before a lock is emitted: every locked version must
  // satisfy every original constraint one by one, not just the merged
  // range. Here 1.2.0 satisfies ^1.0.0 but violates >=1.5.0.
  let imposed = [
    Imposed::{ name: "lib", range: wb_range("^1.0.0"), from: "root", },
    Imposed::{ name: "lib", range: wb_range(">=1.5.0"), from: "a@1.0.0", },
  ]
  let assigned = [Locked::{ name: "lib", version: wb_version("1.2.0"), }]
  match verify_locked(imposed, assigned) {
    Some(c) => assert_eq(c.name, "lib")
    None => abort("verify_locked should have failed")
  }
  let ok_assigned = [Locked::{ name: "lib", version: wb_version("1.5.0"), }]
  assert_true(verify_locked(imposed, ok_assigned) is None)
}
