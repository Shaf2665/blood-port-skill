//! loglens: a tiny log summarizer, the Rust original for the worked port.
use std::collections::HashMap;
use std::fmt;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Level {
    Debug,
    Info,
    Warn,
    Error,
}

impl Level {
    pub fn parse(s: &str) -> Option<Level> {
        match s {
            "DEBUG" => Some(Level::Debug),
            "INFO" => Some(Level::Info),
            "WARN" => Some(Level::Warn),
            "ERROR" => Some(Level::Error),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct Entry {
    pub line: usize,
    pub level: Level,
    pub message: String,
}

#[derive(Debug, PartialEq)]
pub enum LogError {
    MissingLevel { line: usize },
    UnknownLevel { line: usize, text: String },
}

impl fmt::Display for LogError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            LogError::MissingLevel { line } => write!(f, "line {line}: no level"),
            LogError::UnknownLevel { line, text } => write!(f, "line {line}: unknown level {text}"),
        }
    }
}

pub fn parse_line(line: usize, text: &str) -> Result<Entry, LogError> {
    let text = text.trim();
    let (head, rest) = match text.split_once(' ') {
        Some((h, r)) => (h, r.trim()),
        None if text.is_empty() => return Err(LogError::MissingLevel { line }),
        None => (text, ""),
    };
    let level = Level::parse(head).ok_or_else(|| LogError::UnknownLevel {
        line,
        text: head.to_string(),
    })?;
    Ok(Entry { line, level, message: rest.to_string() })
}

pub fn parse_all(input: &str) -> Result<Vec<Entry>, LogError> {
    input
        .lines()
        .enumerate()
        .filter(|(_, l)| !l.trim().is_empty())
        .map(|(i, l)| parse_line(i + 1, l))
        .collect()
}

pub struct Summary {
    pub counts: HashMap<Level, usize>,
    pub top: Vec<(String, usize)>,
}

pub fn summarize(entries: &[Entry], top_n: usize) -> Summary {
    let mut counts: HashMap<Level, usize> = HashMap::new();
    let mut by_msg: HashMap<String, usize> = HashMap::new();
    for e in entries {
        *counts.entry(e.level).or_insert(0) += 1;
        if e.level >= Level::Warn {
            *by_msg.entry(e.message.clone()).or_insert(0) += 1;
        }
    }
    let mut top: Vec<(String, usize)> = by_msg.into_iter().collect();
    top.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    top.truncate(top_n);
    Summary { counts, top }
}

#[cfg(test)]
mod tests {
    use super::*;

    const LOG: &str = "INFO started\nWARN disk slow\n\nERROR db down\nWARN disk slow\nDEBUG tick\n";

    #[test]
    fn parses_and_counts() {
        let entries = parse_all(LOG).unwrap();
        assert_eq!(entries.len(), 5);
        assert_eq!(entries[1].line, 2);
        let s = summarize(&entries, 1);
        assert_eq!(s.counts[&Level::Warn], 2);
        assert_eq!(s.top, vec![("disk slow".to_string(), 2)]);
    }

    #[test]
    fn reports_bad_levels() {
        let err = parse_all("INFO ok\nLOUD hi\n").unwrap_err();
        assert_eq!(err, LogError::UnknownLevel { line: 2, text: "LOUD".into() });
        assert_eq!(err.to_string(), "line 2: unknown level LOUD");
    }

    #[test]
    fn levels_order() {
        assert!(Level::Error > Level::Warn);
        assert_eq!(Level::parse("INFO"), Some(Level::Info));
        assert_eq!(Level::parse("info"), None);
    }
}
