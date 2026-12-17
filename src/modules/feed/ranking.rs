//! Versioned deterministic ranking primitives. Eligibility must be checked before scoring.
#[derive(Clone, Copy, Debug, Default)]
pub struct FeedSignals { pub topic_affinity: f64, pub relationship: f64, pub freshness: f64, pub meaningful_engagement: f64, pub negative_feedback: f64, pub impression_fatigue: f64 }
#[derive(Clone, Copy, Debug)]
pub struct FeedWeights { pub topic: f64, pub relationship: f64, pub freshness: f64, pub engagement: f64, pub negative: f64, pub fatigue: f64 }
impl Default for FeedWeights { fn default()->Self { Self { topic:0.30, relationship:0.22, freshness:0.20, engagement:0.18, negative:0.06, fatigue:0.04 } } }
pub fn score(s: FeedSignals, w: FeedWeights) -> f64 {
 let bounded=|v:f64| v.clamp(0.0,1.0);
 w.topic*bounded(s.topic_affinity)+w.relationship*bounded(s.relationship)+w.freshness*bounded(s.freshness)+w.engagement*bounded(s.meaningful_engagement)-w.negative*bounded(s.negative_feedback)-w.fatigue*bounded(s.impression_fatigue)
}
#[cfg(test)] mod tests { use super::*; #[test] fn negative_feedback_reduces_score(){let a=FeedSignals{topic_affinity:0.8,relationship:0.5,freshness:0.8,meaningful_engagement:0.7,..Default::default()};let b=FeedSignals{negative_feedback:1.0,..a};assert!(score(a,FeedWeights::default())>score(b,FeedWeights::default()));} #[test] fn score_is_bounded_by_feature_clamping(){let s=FeedSignals{topic_affinity:9.0,relationship:9.0,freshness:9.0,meaningful_engagement:9.0,..Default::default()};assert!(score(s,FeedWeights::default())<=1.0);}}
