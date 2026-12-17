use std::collections::HashSet;use uuid::Uuid;
pub const MAX_CANDIDATES:i64=500;
/// Stable UUID deduplication used by candidate sources before scoring.
pub fn deduplicate(ids:impl IntoIterator<Item=Uuid>,limit:usize)->Vec<Uuid>{let mut seen=HashSet::new();let mut out=Vec::new();for id in ids{if seen.insert(id){out.push(id);if out.len()>=limit{break}}}out}
#[cfg(test)]mod tests{use super::*;#[test]fn deduplicates_without_reordering(){let a=Uuid::new_v4();let b=Uuid::new_v4();assert_eq!(deduplicate([a,b,a],10),vec![a,b]);}}
