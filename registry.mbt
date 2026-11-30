///|
/// The resolver's data model: a registry of published package versions
/// and the dependency edges between them.

///|
/// One dependency edge: package `name` must satisfy `range`.
pub struct Dependency {
  name : String
  range : @semver.Range
}

///|
/// One published version of a package, with its own dependencies.
pub struct VersionInfo {
  version : @semver.Version
  deps : Array[Dependency]
}

///|
/// A registry maps package names to their published versions.
/// Implemented as an association list: simple, deterministic, and
/// fast enough for the registries a resolver demo works with.
pub type Registry = Array[(String, Array[VersionInfo])]

///|
pub fn registry_new() -> Registry {
  []
}

///|
/// Add (or replace) the published versions of one package.
pub fn registry_add(
  reg : Registry,
  name : String,
  versions : Array[VersionInfo],
) -> Registry {
  for i in 0..<reg.length() {
    let (n, _) = reg[i]
    if n == name {
      reg[i] = (name, versions)
      return reg
    }
  }
  reg.push((name, versions))
  reg
}

///|
/// The published versions of a package, or an empty list when the
/// registry knows nothing about it.
pub fn registry_versions(reg : Registry, name : String) -> Array[VersionInfo] {
  for i in 0..<reg.length() {
    let (n, vs) = reg[i]
    if n == name {
      return vs
    }
  }
  []
}

///|
/// Parse one dependency edge from a range string, e.g.
/// `dep("lib", "^1.2.0")`.
pub fn parse_dependency(
  name : String,
  range_str : String,
) -> Result[Dependency, String] {
  match @semver.Range::parse(range_str) {
    Ok(r) => Ok(Dependency::{ name, range: r, })
    Err(e) => Err(e)
  }
}

///|
/// Build one published version from a version string and its
/// dependency edges.
pub fn version_info(
  version_str : String,
  deps : Array[Dependency],
) -> Result[VersionInfo, String] {
  match @semver.parse(version_str) {
    Ok(v) => Ok(VersionInfo::{ version: v, deps, })
    Err(e) => Err(e)
  }
}

///|
/// Sort version infos by SemVer precedence, highest first. The
/// resolver tries candidates in this order, so the first solution
/// found is the maximal one.
pub fn sort_desc(infos : Array[VersionInfo]) -> Array[VersionInfo] {
  let out = infos.copy()
  // Simple selection sort: registries in tests and demos are small,
  // and this keeps the ordering obvious and dependency-free.
  for i in 0..<out.length() {
    let mut best = i
    for j in (i + 1)..<out.length() {
      if @semver.compare(out[j].version, out[best].version) > 0 {
        best = j
      }
    }
    if best != i {
      let tmp = out[i]
      out[i] = out[best]
      out[best] = tmp
    }
  }
  out
}
