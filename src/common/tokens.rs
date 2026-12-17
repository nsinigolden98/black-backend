use chrono::{Duration, Utc};
use jsonwebtoken::{encode, Algorithm, EncodingKey, Header};
use serde::{Deserialize, Serialize};
use uuid::Uuid;
use crate::config::Config;
#[derive(Debug,Serialize,Deserialize)] pub struct AccessClaims { pub sub:String, pub sid:String, pub iss:String, pub aud:String, pub iat:usize, pub exp:usize }
pub fn issue_access_token(cfg:&Config,user_id:Uuid,session_id:Uuid)->Result<String,jsonwebtoken::errors::Error>{
 let now=Utc::now(); let claims=AccessClaims{sub:user_id.to_string(),sid:session_id.to_string(),iss:cfg.jwt_issuer.clone(),aud:cfg.jwt_audience.clone(),iat:now.timestamp() as usize,exp:(now+Duration::seconds(cfg.access_token_ttl_seconds as i64)).timestamp() as usize};
 encode(&Header::new(Algorithm::HS256),&claims,&EncodingKey::from_secret(cfg.jwt_access_secret.as_bytes()))
}
