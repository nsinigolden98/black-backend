//! HTTP security headers are installed in main.rs. TLS termination is provided by Render; never expose secrets in response bodies or logs.
pub const CONTENT_TYPE_OPTIONS:&str="nosniff";pub const FRAME_OPTIONS:&str="DENY";pub const REFERRER_POLICY:&str="strict-origin-when-cross-origin";
