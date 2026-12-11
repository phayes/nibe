//! Turns numbers written in plain text in documentation Markdown, such as
//! `2^-31`, `2^31 - 1` or `1.7e38`, into inline math for the book.
use pulldown_cmark::{Event, LinkType, Parser, Tag, TagEnd};
use std::ops::Range;

use super::links;

/// Returns the Markdown `text` with each plain-text number expression in its
/// prose replaced by inline math in GitHub's ``$`...`$`` syntax.
///
/// A number expression is one or more terms joined by ` + ` or ` - `. Each term
/// is a number, or several numbers multiplied with `×` or `·`, as in
/// `1.4 × 2^-63`. At least one number must be a power with an integer base and
/// exponent, such as `2^-31` or `2^(30)`, or in scientific notation, such as
/// `1.7e38`. The others may be plain numbers, as in `2^31 - 1`. The first term
/// may carry a minus sign, as in `-2^31`.
///
/// Code spans, code blocks, HTML, link destinations and existing math are left
/// alone, as are numbers that touch letters, other digits, `^`, `/` or `*`, so
/// identifiers such as `rgb9e5ufloat` and parts of larger formulas such as
/// `1/2^31` stay as written.
pub fn to_math(text: &str) -> String {
    let mut output = String::with_capacity(text.len());
    let mut copied = 0;
    for range in prose_ranges(text) {
        let mut at = range.start;
        while at < range.end {
            match expression(text, range.clone(), at) {
                Some((end, tex)) => {
                    output.push_str(&text[copied..at]);
                    output.push_str("$`");
                    output.push_str(&tex);
                    output.push_str("`$");
                    copied = end;
                    at = end;
                }
                None => at += text[at..].chars().next().map_or(1, char::len_utf8),
            }
        }
    }
    output.push_str(&text[copied..]);
    output
}

// Returns the byte ranges of prose in the Markdown `text`. Runs of text split
// only by line breaks or whitespace form one range, so an expression may wrap
// onto the next line.
fn prose_ranges(text: &str) -> Vec<Range<usize>> {
    let mut ranges: Vec<Range<usize>> = Vec::new();
    // Whether the previous event was prose, so this one may extend its range.
    let mut open = false;
    // Text events that are not prose to rewrite: the contents of code blocks
    // and of inline HTML `<code>` elements, the alt text of images, autolinks,
    // and link text that doubles as a reference label, such as `[2^31]`.
    let mut in_code_block = false;
    let mut html_code_depth = 0usize;
    // For each open link or image, whether its text must be left alone.
    let mut links_kept: Vec<bool> = Vec::new();
    for (event, span) in Parser::new_ext(text, links::options()).into_offset_iter() {
        match &event {
            Event::Start(Tag::CodeBlock(_)) => in_code_block = true,
            Event::End(TagEnd::CodeBlock) => in_code_block = false,
            Event::Start(Tag::Link { link_type, .. }) => links_kept.push(matches!(
                link_type,
                LinkType::Autolink | LinkType::Email | LinkType::Shortcut | LinkType::Collapsed
            )),
            Event::Start(Tag::Image { .. }) => links_kept.push(true),
            Event::End(TagEnd::Link | TagEnd::Image) => {
                links_kept.pop();
            }
            Event::InlineHtml(html) => {
                let tag = html.to_ascii_lowercase();
                if tag.starts_with("</code") {
                    html_code_depth = html_code_depth.saturating_sub(1);
                } else if tag.starts_with("<code") && !tag.ends_with("/>") {
                    html_code_depth += 1;
                }
            }
            _ => {}
        }
        let kept = in_code_block || html_code_depth > 0 || links_kept.contains(&true);
        if kept || !matches!(event, Event::Text(_) | Event::SoftBreak) {
            open = false;
            continue;
        }
        match ranges.last_mut() {
            Some(last)
                if open
                    && span.start >= last.end
                    && text[last.end..span.start].trim().is_empty() =>
            {
                last.end = span.end;
            }
            _ => ranges.push(span),
        }
        open = true;
    }
    ranges
}

// One term, or one factor of a term, of a number expression.
struct Term {
    // The term in TeX, such as `2^{-31}` or `1.4 \times 2^{-63}`.
    tex: String,
    // Whether the term holds a power or a number in scientific notation,
    // rather than only plain numbers.
    notable: bool,
}

// Returns the end and TeX of the number expression that starts at byte `start`
// of `text`, within the prose `range`, or `None` when no expression with a
// power or scientific-notation term starts there.
fn expression(text: &str, range: Range<usize>, start: usize) -> Option<(usize, String)> {
    let prose = &text[..range.end];
    let bytes = prose.as_bytes();

    // A term may not continue a word, a number or a larger formula. The start
    // of the range follows Markdown syntax, which always separates.
    if start > range.start && !separates_before(&prose[..start]) {
        return None;
    }
    let (mut at, first) = term(prose, start, true)?;
    let mut tex = first.tex;
    let mut notable = first.notable;

    // Join further terms written as ` + term` or ` - term`.
    loop {
        let op = skip_space(bytes, at);
        if op == at {
            break;
        }
        let sign = match bytes.get(op) {
            Some(b'+') => '+',
            Some(b'-') => '-',
            _ => break,
        };
        let next = skip_space(bytes, op + 1);
        if next == op + 1 {
            break;
        }
        let Some((end, term)) = term(prose, next, false) else {
            break;
        };
        tex.push_str(&format!(" {sign} {}", term.tex));
        notable |= term.notable;
        at = end;
    }

    // Leave alone an expression that is an operand of a larger formula, such
    // as `1.2 × 2^-24`, `x - 2^31` or `2^31-x`, so its math does not suggest
    // it stands alone.
    let before = text[range.start..start].trim_end().chars().next_back();
    let mut after = prose[at..].trim_start().chars();
    let operand = matches!(before, Some('+' | '-' | '−' | '×' | '·' | '*' | '/'))
        || match after.next() {
            Some('×' | '·' | '*' | '/') => true,
            Some('+' | '-' | '−') => after
                .next()
                .is_some_and(|c| c.is_whitespace() || c.is_alphanumeric()),
            _ => false,
        };
    (notable && !operand).then_some((at, tex))
}

// Returns the end and contents of the term that starts at byte `start` of
// `text`, which ends where the prose range does: one number, or several
// multiplied with `×` or `·`, as in `1.4 × 2^-63`. `signed` allows a leading
// minus sign.
fn term(text: &str, start: usize, signed: bool) -> Option<(usize, Term)> {
    let (mut at, mut term) = factor(text, start, signed)?;
    loop {
        // Find the product sign and the factor after it, with optional spaces.
        let after_space = at + (text[at..].len() - text[at..].trim_start().len());
        let (op, op_tex) = match text[after_space..].chars().next() {
            Some(op @ '×') => (op, " \\times "),
            Some(op @ '·') => (op, " \\cdot "),
            _ => break,
        };
        let op_end = after_space + op.len_utf8();
        let next = op_end + (text[op_end..].len() - text[op_end..].trim_start().len());
        let Some((end, factor)) = factor(text, next, false) else {
            break;
        };
        term.tex.push_str(op_tex);
        term.tex.push_str(&factor.tex);
        term.notable |= factor.notable;
        at = end;
    }
    Some((at, term))
}

// Returns the end and contents of the single number that starts at byte
// `start` of `text`, which ends where the prose range does. `signed` allows a
// leading minus sign.
fn factor(text: &str, start: usize, signed: bool) -> Option<(usize, Term)> {
    let bytes = text.as_bytes();
    let mut tex = String::new();
    let mut at = start;
    if signed && bytes.get(at) == Some(&b'-') {
        tex.push('-');
        at += 1;
    }
    let whole_end = digits(bytes, at);
    if whole_end == at {
        return None;
    }
    let whole = &text[at..whole_end];

    // A power, with its exponent bare or in parentheses: `2^-31`, `2^(30)`.
    let (end, notable) = if bytes.get(whole_end) == Some(&b'^') {
        let paren = bytes.get(whole_end + 1) == Some(&b'(');
        let exponent_start = whole_end + 1 + usize::from(paren);
        let negative = bytes.get(exponent_start) == Some(&b'-');
        let digits_start = exponent_start + usize::from(negative);
        let digits_end = digits(bytes, digits_start);
        if digits_end == digits_start || (paren && bytes.get(digits_end) != Some(&b')')) {
            return None;
        }
        let sign = if negative { "-" } else { "" };
        tex.push_str(&format!(
            "{whole}^{{{sign}{}}}",
            &text[digits_start..digits_end]
        ));
        (digits_end + usize::from(paren), true)
    } else {
        // A plain number or scientific notation: `0.5`, `1.7e38`, `4.7e-10`.
        let mut mantissa_end = whole_end;
        if bytes.get(whole_end) == Some(&b'.') {
            let fraction_end = digits(bytes, whole_end + 1);
            if fraction_end > whole_end + 1 {
                mantissa_end = fraction_end;
            }
        }
        tex.push_str(&text[at..mantissa_end]);
        match scientific_exponent(text, bytes, mantissa_end) {
            Some((end, exponent)) => {
                tex.push_str(&format!(" \\times 10^{{{exponent}}}"));
                (end, true)
            }
            None => (mantissa_end, false),
        }
    };
    separates_after(&text[end..]).then_some((end, Term { tex, notable }))
}

// Returns the end of the exponent and its value as written, without a plus
// sign, when `e` or `E` and an exponent start at byte `start`.
fn scientific_exponent(text: &str, bytes: &[u8], start: usize) -> Option<(usize, String)> {
    if !matches!(bytes.get(start), Some(b'e' | b'E')) {
        return None;
    }
    let sign_end = start + 1;
    let (sign, digits_start) = match bytes.get(sign_end) {
        Some(b'-') => ("-", sign_end + 1),
        Some(b'+') => ("", sign_end + 1),
        _ => ("", sign_end),
    };
    let digits_end = digits(bytes, digits_start);
    (digits_end > digits_start).then(|| {
        (
            digits_end,
            format!("{sign}{}", &text[digits_start..digits_end]),
        )
    })
}

// Returns the end of the run of ASCII digits starting at byte `start`.
fn digits(bytes: &[u8], start: usize) -> usize {
    start
        + bytes.get(start..).map_or(0, |rest| {
            rest.iter().take_while(|b| b.is_ascii_digit()).count()
        })
}

// Returns the end of the run of whitespace starting at byte `start`.
fn skip_space(bytes: &[u8], start: usize) -> usize {
    start
        + bytes.get(start..).map_or(0, |rest| {
            rest.iter().take_while(|b| b.is_ascii_whitespace()).count()
        })
}

// Whether a term may start right after the text `before`.
fn separates_before(before: &str) -> bool {
    !before
        .chars()
        .next_back()
        .is_some_and(|c| c.is_alphanumeric() || matches!(c, '_' | '.' | '^' | '/' | '*'))
}

// Whether a term may end right before the text `after`. A period or comma ends
// a term unless a digit follows it, as in `2^31.5` or `1,000`.
fn separates_after(after: &str) -> bool {
    let mut chars = after.chars();
    match chars.next() {
        None => true,
        Some('.' | ',') => !chars.next().is_some_and(|c| c.is_ascii_digit()),
        Some(c) => !(c.is_alphanumeric() || matches!(c, '_' | '^' | '/' | '*' | '(')),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rewrites_powers_and_scientific_notation() {
        assert_eq!(
            to_math("From 2^-31 to 2^30, about 4.7e-10 to 1.1e9."),
            "From $`2^{-31}`$ to $`2^{30}`$, about $`4.7 \\times 10^{-10}`$ to $`1.1 \\times 10^{9}`$."
        );
        assert_eq!(
            to_math("No larger than 2^127, about 1.7e38; 1e+5 and 2E3."),
            "No larger than $`2^{127}`$, about $`1.7 \\times 10^{38}`$; \
             $`1 \\times 10^{5}`$ and $`2 \\times 10^{3}`$."
        );
        assert_eq!(
            to_math("Exponent in parentheses: 2^(30), 2^(-24)."),
            "Exponent in parentheses: $`2^{30}`$, $`2^{-24}`$."
        );
        assert_eq!(to_math("Base ten: 10^4."), "Base ten: $`10^{4}`$.");
    }

    #[test]
    fn joins_sums_and_differences() {
        assert_eq!(
            to_math("Up to 2^31 - 1 items."),
            "Up to $`2^{31} - 1`$ items."
        );
        assert_eq!(
            to_math("It lies in [-2^126 + 2^63, 2^126]."),
            "It lies in [$`-2^{126} + 2^{63}`$, $`2^{126}`$]."
        );
        assert_eq!(
            to_math("Below 1 - 2^-24 always."),
            "Below $`1 - 2^{-24}`$ always."
        );
        // An expression may wrap onto the next line of a paragraph.
        assert_eq!(
            to_math("Up to 2^31 -\n1 items."),
            "Up to $`2^{31} - 1`$ items."
        );
    }

    #[test]
    fn leaves_operands_of_larger_formulas_alone() {
        let text = "About 2^-24 × k, 1.2 × 2^-24 / s, then (x) + 2^-20 / cos(y), π - 2^-20, \
                    x-2^31, 2^31-1, 2^31-x, 2^-24 * k, 2^-24 + x, 2^-24 - the smallest, \
                    2^31 + 1,000 and α2^3.";
        assert_eq!(to_math(text), text);
    }

    #[test]
    fn joins_products() {
        assert_eq!(
            to_math("Up to about 1.4 × 2^-63, sqrt(2) times that."),
            "Up to about $`1.4 \\times 2^{-63}`$, sqrt(2) times that."
        );
        assert_eq!(
            to_math("Within 5·2^-11, or 1 - 3 × 2^-24."),
            "Within $`5 \\cdot 2^{-11}`$, or $`1 - 3 \\times 2^{-24}`$."
        );
        // Products of plain numbers, such as sizes, are not rewritten.
        assert_eq!(
            to_math("A 4×4 matrix, a 3 × 3 block."),
            "A 4×4 matrix, a 3 × 3 block."
        );
    }

    #[test]
    fn leaves_plain_numbers_code_and_math_alone() {
        let text = "Plain 3 - 4 and 0.5, `2^31 - 1`, `1e-6 * l`, $`2^{32}`$, \
                    [link](https://example.com/2^31).\n\n\
                    ```wgsl\nlet x = 1e-6;\n```\n";
        assert_eq!(to_math(text), text);
    }

    #[test]
    fn leaves_autolinks_reference_labels_html_code_and_alt_text_alone() {
        let text = "<https://example.com/?limit=2^31>, [2^31][] and [2^-24], \
                    <code>2^31</code>, ![2^31](image.png).\n\n\
                    [2^31]: https://example.com\n\
                    [2^-24]: https://example.com\n";
        assert_eq!(to_math(text), text);
        // A reference link's own text is not its label, so it is rewritten.
        assert_eq!(
            to_math("[2^31][limit]\n\n[limit]: https://example.com\n"),
            "[$`2^{31}`$][limit]\n\n[limit]: https://example.com\n"
        );
    }

    #[test]
    fn leaves_code_blocks_with_blank_lines_alone() {
        let text = "```wgsl\nlet x = 0.0;\n\nlet epsilon = 1e-6;\n```\n";
        assert_eq!(to_math(text), text);
    }

    #[test]
    fn leaves_numbers_inside_words_and_formulas_alone() {
        let text = "rgb9e5ufloat, simplexNoise3D, 0x1e5, v1.5e3, x^2, 1/2^31, \
                    2^31/2, 4*2^3, 2^(31 - n), 2^(bits - 1), 2^10t, 2^31.5, 1.";
        assert_eq!(to_math(text), text);
    }

    #[test]
    fn rewrites_inside_emphasis_lists_and_link_text() {
        assert_eq!(
            to_math("- *2^31* and [2^-24](https://example.com)"),
            "- *$`2^{31}`$* and [$`2^{-24}`$](https://example.com)"
        );
    }

    #[test]
    fn a_minus_sign_after_a_space_negates_the_number() {
        assert_eq!(
            to_math("From -2^31 to 2^31, and x -2^31."),
            "From $`-2^{31}`$ to $`2^{31}`$, and x $`-2^{31}`$."
        );
    }
}
