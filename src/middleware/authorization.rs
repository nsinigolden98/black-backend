// Central policy helpers. Every data access must also enforce ownership/privacy in SQL.
#[derive(Clone, Copy, Debug)] pub enum Permission { Read, Create, Update, Delete, Moderate, Admin }
