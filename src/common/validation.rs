pub fn non_empty(value: &str, max_chars: usize) -> bool { let v=value.trim(); !v.is_empty() && v.chars().count() <= max_chars }
pub fn safe_page_size(requested: i64) -> i64 { requested.clamp(1, 100) }
