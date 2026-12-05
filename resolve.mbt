///|
/// The resolver: backtracking dependency-graph resolution.

///|
/// One locked package: the version chosen for a package name.
pub struct Locked {
  name : String
  version : @semver.Version
}

///|
/// One constraint imposed on a package, with its source for the
/// conflict report: `"root"` for a top-level requirement, or
/// `"lib@1.2.0"` for a dependency edge of a chosen version.
pub struct Imposed {
  name : String
  range : @semver.Range
  from : String
}

///|
/// A failed resolution: which package could not be satisfied, the
/// constraints imposed on it, and the versions that were available.
pub struct Conflict {
  name : String
  constraints : Array[Imposed]
  available : Array[@semver.Version]
}

///|
/// The outcome of a resolution.
pub enum ResolveResult {
  Solved(Array[Locked])
  Conflict(Conflict)
}

///|
/// The constraints imposed on one package, in imposition order.
fn imposed_for(imposed : Array[Imposed], name : String) -> Array[Imposed] {
  let out : Array[Imposed] = []
  for c in imposed {
    if c.name == name {
      out.push(c)
    }
  }
  out
}

///|
/// The merged range of a package's constraints: the intersection of
/// every range imposed on it so far.
fn merged_range(constraints : Array[Imposed]) -> @semver.Range {
  let mut acc = constraints[0].range
  for i in 1..<constraints.length() {
    acc = acc.intersect(constraints[i].range)
  }
  acc
}

///|
/// The first package with constraints but no assignment yet, in
/// imposition order; `None` when every constrained package is locked.
fn pick_unassigned(
  imposed : Array[Imposed],
  assigned : Array[Locked],
) -> String? {
  for c in imposed {
    let mut found = false
    for l in assigned {
      if l.name == c.name {
        found = true
      }
    }
    if !found {
      return Some(c.name)
    }
  }
  None
}

///|
/// Check every assigned package against its merged range. A new edge
/// may constrain a package that is already locked; when the locked
/// version no longer satisfies the merged range, the branch is dead
/// and this returns the conflict that explains it.
fn check_assigned(
  reg : Registry,
  imposed : Array[Imposed],
  assigned : Array[Locked],
) -> Conflict? {
  for l in assigned {
    let constraints = imposed_for(imposed, l.name)
    if constraints.length() == 0 {
      continue
    }
    let merged = merged_range(constraints)
    if !merged.satisfies(l.version) {
      let available : Array[@semver.Version] = []
      for info in sort_desc(registry_versions(reg, l.name)) {
        if merged.satisfies(info.version) {
          available.push(info.version)
        }
      }
      return Some(Conflict::{ name: l.name, constraints, available, })
    }
  }
  None
}

///|
fn copy_imposed(a : Array[Imposed]) -> Array[Imposed] {
  let out : Array[Imposed] = []
  for x in a {
    out.push(x)
  }
  out
}

///|
fn copy_locked(a : Array[Locked]) -> Array[Locked] {
  let out : Array[Locked] = []
  for x in a {
    out.push(x)
  }
  out
}

///|
/// Final guard before a lock is emitted: re-check every locked
/// version against every original constraint imposed on its package,
/// one by one. The merged (intersected) range is only an
/// optimization; a lock is valid only if it satisfies the original
/// constraints themselves. If any check fails, the branch is dead --
/// report the conflict instead of emitting a bad lockfile.
fn verify_locked(
  imposed : Array[Imposed],
  assigned : Array[Locked],
) -> Conflict? {
  for l in assigned {
    let constraints = imposed_for(imposed, l.name)
    for c in constraints {
      if !c.range.satisfies(l.version) {
        return Some(Conflict::{ name: l.name, constraints, available: [], })
      }
    }
  }
  None
}

///|
/// Depth-first resolution: assign one package at a time, trying its
/// candidate versions highest-first, and backtrack on failure. The
/// first solution found is maximal: every package gets the highest
/// version its constraints allow.
fn solve(
  reg : Registry,
  imposed : Array[Imposed],
  assigned : Array[Locked],
) -> ResolveResult {
  match pick_unassigned(imposed, assigned) {
    None =>
      // Final guard: re-check every locked version against every
      // original constraint imposed on its package, one by one (see
      // `verify_locked`). A lock is emitted only if it passes.
      match verify_locked(imposed, assigned) {
        Some(c) => Conflict(c)
        None => Solved(assigned)
      }
    Some(name) => {
      let constraints = imposed_for(imposed, name)
      let merged = merged_range(constraints)
      if merged.is_empty() {
        return Conflict(Conflict::{ name, constraints, available: [], })
      }
      let candidates = sort_desc(registry_versions(reg, name))
      let tried : Array[@semver.Version] = []
      let mut deep_conflict : Conflict? = None
      for info in candidates {
        if !merged.satisfies(info.version) {
          continue
        }
        tried.push(info.version)
        let new_imposed = copy_imposed(imposed)
        let from = name + "@" + info.version.to_string()
        for d in info.deps {
          new_imposed.push(Imposed::{ name: d.name, range: d.range, from, })
        }
        let new_assigned = copy_locked(assigned)
        new_assigned.push(Locked::{ name, version: info.version, })
        match check_assigned(reg, new_imposed, new_assigned) {
          Some(c) => {
            if deep_conflict is None {
              deep_conflict = Some(c)
            }
            continue
          }
          None => ()
        }
        match solve(reg, new_imposed, new_assigned) {
          Solved(locked) => return Solved(locked)
          Conflict(c) => if deep_conflict is None { deep_conflict = Some(c) }
        }
      }
      match deep_conflict {
        Some(c) => Conflict(c)
        None => Conflict(Conflict::{ name, constraints, available: tried, })
      }
    }
  }
}

///|
/// Resolve the root requirements against the registry. Returns a
/// consistent lockfile, or the conflict that made resolution fail.
pub fn resolve(reg : Registry, root : Array[Dependency]) -> ResolveResult {
  let imposed : Array[Imposed] = []
  for d in root {
    imposed.push(Imposed::{ name: d.name, range: d.range, from: "root", })
  }
  solve(reg, imposed, [])
}

///|
/// Render a lockfile as `name@version` lines, in resolution order.
pub fn lockfile_text(locked : Array[Locked]) -> String {
  let lines : Array[String] = []
  for l in locked {
    lines.push(l.name + "@" + l.version.to_string())
  }
  join_lines(lines)
}

///|
fn join_lines(lines : Array[String]) -> String {
  let mut out = ""
  for i, line in lines {
    if i > 0 {
      out += "\n"
    }
    out += line
  }
  out
}

///|
/// Render a conflict as a human-readable report: the package, every
/// constraint imposed on it with its source, and what was available.
pub fn conflict_text(c : Conflict) -> String {
  let mut out = "cannot resolve " + c.name + ":"
  for imp in c.constraints {
    out += "\n  requires " + imp.range.to_string() + " (from " + imp.from + ")"
  }
  if c.available.length() == 0 {
    out += "\n  no published version satisfies all of the above"
  } else {
    out += "\n  " +
      c.available.length().to_string() +
      " version(s) satisfy the merged range but lead to conflicts"
  }
  out
}
