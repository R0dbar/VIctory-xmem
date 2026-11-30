//! `VICTORY_SHADER_BLANK=<text>:<slot>+<dword>,...`, a diagnostic (builds
//! with diagnostics only): in the shaders whose container holds `text` (a
//! program name or a part of one, `_UNDERWATER`), the views loaded from those
//! table places (as frame listings name them: `Srv s0+312` is `0+312`) read
//! the host's null view, so zeros. To find which input of a program makes a
//! picture wrong, by leaving them out a few at a time.

use std::sync::OnceLock;

struct Spec {
    text: Vec<u8>,
    places: Vec<(u8, u32)>,
}

fn spec() -> Option<&'static Spec> {
    static SPEC: OnceLock<Option<Spec>> = OnceLock::new();
    SPEC.get_or_init(|| {
        if !cfg!(feature = "diagnostics") {
            return None;
        }
        parse(&std::env::var("VICTORY_SHADER_BLANK").ok()?)
    })
    .as_ref()
}

fn parse(text: &str) -> Option<Spec> {
    let (name, places) = text.split_once(':')?;
    let places: Vec<(u8, u32)> = places
        .split(',')
        .filter_map(|p| {
            let (slot, dword) = p.trim().split_once('+')?;
            Some((slot.trim().parse().ok()?, dword.trim().parse().ok()?))
        })
        .collect();
    (!name.is_empty() && !places.is_empty()).then(|| Spec {
        text: name.as_bytes().to_vec(),
        places,
    })
}

pub fn applies_to(container: &[u8]) -> bool {
    spec().is_some_and(|s| {
        container
            .windows(s.text.len())
            .any(|w| w == s.text.as_slice())
    })
}

/// Whether the view at table place `(slot, dword)` reads the null view.
pub(crate) fn blanked(place: (u8, u32)) -> bool {
    spec().is_some_and(|s| s.places.contains(&place))
}

/// Part of the cache key of a translation it applies to.
pub fn revision() -> String {
    format!(
        "victory shader blank 1 {}",
        std::env::var("VICTORY_SHADER_BLANK").unwrap_or_default()
    )
}

#[cfg(test)]
mod tests {
    #[test]
    fn places_parse_as_listings_name_them() {
        let s = super::parse("_UNDERWATER:0+8, 0+312,x,1+4").unwrap();
        assert_eq!(s.text, b"_UNDERWATER");
        assert_eq!(s.places, [(0, 8), (0, 312), (1, 4)]);
        assert!(super::parse(":0+8").is_none());
        assert!(super::parse("_UNDERWATER:").is_none());
        assert!(super::parse("_UNDERWATER").is_none());
    }
}

#[cfg(test)]
mod probe {
    /// The translation of the container `VICTORY_BLANK_PROBE` names, by its
    /// hash: run with and without `VICTORY_SHADER_BLANK` to see it apply.
    #[test]
    fn blank_probe() {
        let Some(path) = std::env::var_os("VICTORY_BLANK_PROBE") else {
            return;
        };
        crate::emit::set_view_heap_limit(2_097_151);
        let bytes = std::fs::read(path).unwrap();
        let shader = crate::emit::translate(&bytes).unwrap();
        eprintln!(
            "applies {} dxil {} bytes {}",
            super::applies_to(&bytes),
            shader.dxil.len(),
            blake3::hash(&shader.dxil).to_hex()
        );
    }
}
