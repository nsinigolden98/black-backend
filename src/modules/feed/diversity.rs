pub const MAX_POSTS_PER_AUTHOR:i64=3;
/// Select ranked items while limiting repeated authors; preserves score order.
pub fn author_cap<T,F>(items:impl IntoIterator<Item=T>,author:F,per_author:usize,limit:usize)->Vec<T>where F:Fn(&T)->uuid::Uuid{let mut counts=std::collections::HashMap::new();let mut out=Vec::new();for item in items{let count=counts.entry(author(&item)).or_insert(0usize);if *count>=per_author{continue}*count+=1;out.push(item);if out.len()>=limit{break}}out}
#[cfg(test)]mod tests{use super::*;use uuid::Uuid;#[test]fn caps_repeated_authors(){let a=Uuid::new_v4();let b=Uuid::new_v4();let items=vec![(a,1),(a,2),(a,3),(a,4),(b,5)];let selected=author_cap(items,|x|x.0,3,10);assert_eq!(selected.len(),4);assert_eq!(selected.iter().filter(|x|x.0==a).count(),3);}}
