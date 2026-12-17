use serde::{Deserialize,Serialize};
#[derive(Deserialize)] pub struct RegisterRequest{pub email:String,pub password:String,pub username:Option<String>,pub display_name:Option<String>}
#[derive(Deserialize)] pub struct VerifyOtpRequest{pub email:String,pub code:String}
#[derive(Deserialize)] pub struct LoginRequest{pub email:String,pub password:String}
#[derive(Deserialize)] pub struct RefreshRequest{pub refresh_token:String}
#[derive(Deserialize)] pub struct LogoutRequest{pub refresh_token:String}
#[derive(Deserialize)] pub struct PasswordResetRequest{pub email:String}
#[derive(Deserialize)] pub struct PasswordResetConfirm{pub email:String,pub code:String,pub new_password:String}
#[derive(Serialize)] pub struct AuthResponse{pub access_token:String,pub refresh_token:String,pub token_type:&'static str,pub expires_in:u64,pub user_id:String}
#[derive(Serialize)] pub struct MessageResponse{pub message:&'static str}
