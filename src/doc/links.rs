//! Finds symbol links in documentation Markdown, such as ``[`div_ceil`]`` or
//! `[ceiling division](nibe_gpu::math::integer::division::div_ceil)`.
use pulldown_cmark::{BrokenLink, CowStr, Event, LinkType, Options, Parser, Tag};
use std::ops::Range;

/// A symbol link in a piece of documentation text.
#[derive(Debug, PartialEq, Eq)]
pub struct SymbolLink {
    /// The byte range of the whole link in the text.
    pub span: Range<usize>,
    /// Where the link's bracketed text ends: the destination written in place
    /// of the symbol path goes after this byte.
    pub label_end: usize,
    /// The symbol path the link names, such as `div_ceil` or
    /// `nibe_gpu::math::integer::division::div_ceil`.
    pub path: String,
}

/// A link that names a symbol path in a form the generator cannot rewrite,
/// such as an inline link with a title.
#[derive(Debug, PartialEq, Eq)]
pub struct Malformed {
    /// The byte range of the link in the text.
    pub span: Range<usize>,
    /// Why the link cannot be used.
    pub reason: String,
}

/// Returns the symbol links in the Markdown `text`, in order, and the links
/// that name a symbol path in an unsupported form.
///
/// A symbol link is either a shortcut link whose text is a single code span
/// holding a symbol path, with no matching reference definition, or an inline
/// link whose destination is a symbol path. Code spans and blocks, links to
/// URLs or files, reference links with definitions, and bracketed prose are
/// not symbol links.
pub fn find(text: &str) -> (Vec<SymbolLink>, Vec<Malformed>) {
    // Turn an undefined shortcut such as [`name`] into a link whose destination
    // is the symbol path, so it appears among the parsed links below.
    let callback = |link: BrokenLink<'_>| {
        let path = code_path(&link.reference)?;
        (link.link_type == LinkType::Shortcut)
            .then(|| (CowStr::from(path.to_owned()), CowStr::from("")))
    };
    let parser = Parser::new_with_broken_link_callback(text, options(), Some(callback));

    let mut links = Vec::new();
    let mut malformed = Vec::new();
    for (event, span) in parser.into_offset_iter() {
        let Event::Start(Tag::Link {
            link_type,
            dest_url,
            title,
            ..
        }) = event
        else {
            continue;
        };
        match link_type {
            // The whole source of a shortcut link is its bracketed text.
            LinkType::ShortcutUnknown => links.push(SymbolLink {
                label_end: span.end,
                path: dest_url.into_string(),
                span,
            }),
            LinkType::Inline if is_symbol_path(&dest_url) => {
                // Keep the bracketed text and replace the "(path)" after it.
                let suffix = format!("({dest_url})");
                if title.is_empty() && text[span.clone()].ends_with(&suffix) {
                    links.push(SymbolLink {
                        label_end: span.end - suffix.len(),
                        path: dest_url.into_string(),
                        span,
                    });
                } else {
                    malformed.push(Malformed {
                        span,
                        reason: format!("write a link to {dest_url} as [text]({dest_url})"),
                    });
                }
            }
            _ => {}
        }
    }
    (links, malformed)
}

/// The Markdown extensions mdBook enables, so links parse as they do in the book.
pub fn options() -> Options {
    Options::ENABLE_TABLES
        | Options::ENABLE_FOOTNOTES
        | Options::ENABLE_STRIKETHROUGH
        | Options::ENABLE_TASKLISTS
        | Options::ENABLE_HEADING_ATTRIBUTES
}

/// Returns the symbol path in `label` when it is a single code span holding
/// one, such as `` `div_ceil` `` or ``` `` div_ceil `` ```.
fn code_path(label: &str) -> Option<&str> {
    // The span opens and closes with the same run of backticks.
    let fence = &label[..label.len() - label.trim_start_matches('`').len()];
    let content = label.strip_prefix(fence)?.strip_suffix(fence)?;
    if fence.is_empty() {
        return None;
    }
    // Markdown drops one space from each end when both ends have one.
    let path = content
        .strip_prefix(' ')
        .and_then(|rest| rest.strip_suffix(' '))
        .unwrap_or(content);
    is_symbol_path(path).then_some(path)
}

/// Whether `text` is one or more WESL identifiers separated by `::`.
pub fn is_symbol_path(text: &str) -> bool {
    text.split("::").all(|segment| {
        let mut chars = segment.chars();
        chars.next().is_some_and(|c| c.is_alphabetic() || c == '_')
            && chars.all(|c| c.is_alphanumeric() || c == '_')
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Returns the source text of each symbol link in `text` with its path.
    fn found(text: &str) -> Vec<(&str, &str, String)> {
        let (links, malformed) = find(text);
        assert_eq!(malformed, []);
        links
            .into_iter()
            .map(|link| {
                (
                    &text[link.span.start..link.label_end],
                    &text[link.label_end..link.span.end],
                    link.path,
                )
            })
            .collect()
    }

    #[test]
    fn finds_code_shortcuts_and_inline_symbol_paths() {
        assert_eq!(
            found("See [`div_euclid`] and [ceiling division](nibe_gpu::math::div_ceil)."),
            [
                ("[`div_euclid`]", "", "div_euclid".to_owned()),
                (
                    "[ceiling division]",
                    "(nibe_gpu::math::div_ceil)",
                    "nibe_gpu::math::div_ceil".to_owned()
                ),
            ]
        );
    }

    #[test]
    fn leaves_code_urls_prose_and_defined_references_alone() {
        let text = "Plain `div_ceil`, [0, `t`], [`t`, 1], [`a + b`], [prose], \
                    [book](../known_issues.md#x), [web](https://example.com), \
                    [`defined`] and [text][`defined`].\n\n\
                    ```wgsl\n[`in_fence`]\n```\n\n    [`indented`]\n\n\
                    [`defined`]: https://example.com\n";
        assert_eq!(found(text), []);
    }

    #[test]
    fn code_spans_may_use_longer_fences_and_padding() {
        assert_eq!(code_path("``a``"), Some("a"));
        assert_eq!(code_path("` a `"), Some("a"));
        assert_eq!(code_path("``a`"), None);
        assert_eq!(code_path("`a``"), None);
        assert_eq!(code_path("` a`"), None);
        assert_eq!(code_path("a"), None);
    }

    #[test]
    fn reports_inline_symbol_links_with_titles() {
        let text = "[x](div_ceil \"title\")";
        let (links, malformed) = find(text);
        assert_eq!(links, []);
        assert_eq!(malformed.len(), 1);
        assert_eq!(malformed[0].span, 0..text.len());
    }

    #[test]
    fn symbol_paths_are_identifiers_joined_by_double_colons() {
        for path in ["a", "_a1", "nibe_gpu::math::div_ceil", "Pair_u32"] {
            assert!(is_symbol_path(path), "{path}");
        }
        for path in ["", "1a", "a::", "::a", "a:b", "a.md", "a b", "#a", "a-b"] {
            assert!(!is_symbol_path(path), "{path}");
        }
    }
}
