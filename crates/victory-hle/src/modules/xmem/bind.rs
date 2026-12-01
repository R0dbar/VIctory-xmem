use super::*;

#[derive(Clone, Copy, PartialEq)]
enum Mode {
    Open,
    Replace,
    Close,
    /// Nothing to do: the address has no page and gets none, or has the very
    /// page it is to get.
    Empty,
}

fn mode(physical: &Physical, op: &Op) -> Mode {
    match (physical.views.get(&op.at), &op.slice) {
        // Unmapped and mapped again, the title's threads waiting, to show
        // what it showed (RAZDA4A-XEN 3d5e949).
        (Some(a), Some(b)) if skip_same() && same_page(a, b) => Mode::Empty,
        (Some(_), Some(_)) => Mode::Replace,
        (Some(_), None) => Mode::Close,
        (None, Some(_)) => Mode::Open,
        (None, None) => Mode::Empty,
    }
}

fn same_page(a: &Slice, b: &Slice) -> bool {
    Arc::ptr_eq(&a.section, &b.section) && a.index == b.index
}

/// `VICTORY_REMAP_SAME_SKIP=0`: such pages are mapped again, as before.
fn skip_same() -> bool {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    *ON.get_or_init(|| std::env::var_os("VICTORY_REMAP_SAME_SKIP").is_none_or(|v| v != "0"))
}

#[cfg(test)]
mod same_page_tests {
    use super::*;

    #[test]
    fn the_same_page_is_the_same_section_and_index() {
        let section = || {
            Arc::new(Section {
                handle: std::ptr::null_mut(),
                um: u32::MAX,
                pages: 2,
                home: Mutex::new(Home {
                    window: 0,
                    settled: true,
                }),
            })
        };
        let (a, b) = (section(), section());
        let page = |section: &Arc<Section>, index| Slice {
            section: section.clone(),
            index,
        };
        assert!(same_page(&page(&a, 1), &page(&a, 1)));
        assert!(!same_page(&page(&a, 1), &page(&a, 0)));
        assert!(!same_page(&page(&a, 1), &page(&b, 1)));
        // Not sections of the host's: they are not given back.
        std::mem::forget((a, b));
    }
}

fn compatible(first: &Op, next: &Op, n: usize) -> bool {
    first.at.checked_add(n * PAGE) == Some(next.at)
        && match (&first.slice, &next.slice) {
            (Some(a), Some(b)) => {
                Arc::ptr_eq(&a.section, &b.section) && a.index.checked_add(n) == Some(b.index)
            }
            (None, None) => true,
            _ => false,
        }
}

fn run(physical: &mut Physical, ops: &[Op], mode: Mode) -> bool {
    if mode == Mode::Empty {
        return true;
    }
    let base = ops[0].at;
    let len = ops.len() * PAGE;
    if mode != Mode::Open {
        victory_gpu::title_memory_unmapping(base, len);
    }
    let Some(first) = &ops[0].slice else {
        let Some(gone) = victory_gpu::um::lazy::unbind(base, len) else {
            return false;
        };
        for op in ops {
            physical.views.remove(&op.at);
        }
        return gone;
    };
    first.section.settle(base);
    match victory_gpu::um::lazy::bind(first.section.um, (first.index * PAGE) as u64, len, base) {
        Some(true) => {}
        _ => return false,
    }
    for op in ops {
        let s = op.slice.as_ref().unwrap();
        physical.views.insert(op.at, s.clone());
    }
    victory_gpu::title_memory_remapped(base, len);
    for op in ops {
        let s = op.slice.as_ref().unwrap();
        victory_gpu::title_memory_view(
            op.at,
            PAGE,
            s.section.handle as usize,
            (s.index * PAGE) as u64,
        );
    }
    static CALLS: [AtomicU64; 3] = [const { AtomicU64::new(0) }; 3];
    let pages = CALLS[0].fetch_add(ops.len() as u64, Ordering::Relaxed) + ops.len() as u64;
    if mode == Mode::Replace {
        CALLS[2].fetch_add(ops.len() as u64, Ordering::Relaxed);
    }
    let runs = CALLS[1].fetch_add(1, Ordering::Relaxed) + 1;
    if runs.is_power_of_two() {
        tracing::info!(
            pages,
            runs,
            replacements = CALLS[2].load(Ordering::Relaxed),
            "lazy page binding runs"
        );
    }
    true
}

pub(super) fn apply(physical: &mut Physical, ops: Vec<Op>) -> bool {
    let mut ops = ops.into_iter().peekable();
    let mut ok = true;
    while let Some(first) = ops.next() {
        let kind = mode(physical, &first);
        let mut group = vec![first];
        while ops
            .peek()
            .is_some_and(|p| mode(physical, p) == kind && compatible(&group[0], p, group.len()))
        {
            group.push(ops.next().unwrap());
        }
        if !run(physical, &group, kind) {
            tracing::warn!(
                at = format_args!("{:#x}", group[0].at),
                pages = group.len(),
                "the driver did not map pages in the table"
            );
            ok = false;
        }
    }
    ok
}
