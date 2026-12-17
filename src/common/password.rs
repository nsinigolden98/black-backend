use argon2::{password_hash::{rand_core::OsRng, PasswordHash, PasswordHasher, PasswordVerifier, SaltString}, Argon2};
use crate::common::errors::AppError;
pub fn hash_password(password: &str) -> Result<String, AppError> {
 if password.len() < 12 || password.len() > 1024 { return Err(AppError::BadRequest("Password must be 12–1024 bytes.".into())); }
 let salt = SaltString::generate(&mut OsRng);
 Argon2::default().hash_password(password.as_bytes(), &salt).map(|h| h.to_string()).map_err(|_| AppError::Internal)
}
pub fn verify_password(password: &str, encoded: &str) -> bool {
 if encoded.starts_with("$2a$") || encoded.starts_with("$2b$") || encoded.starts_with("$2y$") { return bcrypt::verify(password, encoded).unwrap_or(false); }
 PasswordHash::new(encoded).ok().is_some_and(|parsed| Argon2::default().verify_password(password.as_bytes(), &parsed).is_ok())
}
pub fn needs_upgrade(encoded:&str)->bool{encoded.starts_with("$2a$")||encoded.starts_with("$2b$")||encoded.starts_with("$2y$")}
#[cfg(test)] mod tests { use super::*; #[test] fn password_hash_verifies_only_original() { let h=hash_password("correct horse battery staple").unwrap(); assert!(verify_password("correct horse battery staple",&h)); assert!(!verify_password("wrong password",&h)); } }
#[cfg(test)]mod tests{use super::*;#[test]fn legacy_supabase_bcrypt_hash_verifies_and_is_upgraded(){let legacy=bcrypt::hash("legacy-test-password",4).unwrap();assert!(verify_password("legacy-test-password",&legacy));assert!(!verify_password("wrong-password",&legacy));assert!(needs_upgrade(&legacy));let modern=hash_password("legacy-test-password").unwrap();assert!(verify_password("legacy-test-password",&modern));assert!(!needs_upgrade(&modern));}}
