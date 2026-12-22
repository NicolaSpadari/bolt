//! BOLT: toolbar of the markdown preview, which has no breadcrumbs or quick actions: buffer search and a toggle for
//! the content width (`markdown_preview.limit_content_width`, saved in the user settings).

use fs::Fs;
use gpui::{Entity, EventEmitter, FocusHandle, Subscription};
use markdown_preview::{
    markdown_preview_settings::MarkdownPreviewSettings, markdown_preview_view::MarkdownPreviewView,
};
use search::{BufferSearchBar, buffer_search};
use settings::{Settings as _, update_settings_file};
use ui::{IconButton, IconName, IconSize, Tooltip, prelude::*};
use workspace::{ToolbarItemEvent, ToolbarItemLocation, ToolbarItemView, item::ItemHandle};

pub struct MarkdownPreviewToolbar {
    buffer_search_bar: Entity<BufferSearchBar>,
    preview_focus_handle: Option<FocusHandle>,
    _buffer_search_bar_subscription: Subscription,
}

impl MarkdownPreviewToolbar {
    pub fn new(buffer_search_bar: Entity<BufferSearchBar>, cx: &mut Context<Self>) -> Self {
        let subscription = cx.observe(&buffer_search_bar, |_, _, cx| cx.notify());
        Self {
            buffer_search_bar,
            preview_focus_handle: None,
            _buffer_search_bar_subscription: subscription,
        }
    }
}

impl EventEmitter<ToolbarItemEvent> for MarkdownPreviewToolbar {}

impl ToolbarItemView for MarkdownPreviewToolbar {
    fn set_active_pane_item(
        &mut self,
        active_pane_item: Option<&dyn ItemHandle>,
        _: &mut Window,
        cx: &mut Context<Self>,
    ) -> ToolbarItemLocation {
        self.preview_focus_handle = active_pane_item
            .filter(|item| item.downcast::<MarkdownPreviewView>().is_some())
            .map(|item| item.item_focus_handle(cx));
        if self.preview_focus_handle.is_some() {
            ToolbarItemLocation::PrimaryRight
        } else {
            ToolbarItemLocation::Hidden
        }
    }
}

impl Render for MarkdownPreviewToolbar {
    fn render(&mut self, _: &mut Window, cx: &mut Context<Self>) -> impl IntoElement {
        let search_deployed = !self.buffer_search_bar.read(cx).is_dismissed();
        let full_width = MarkdownPreviewSettings::get_global(cx).max_width.is_none();
        let (width_icon, width_tooltip) = if full_width {
            (IconName::Minimize, "Limit Content Width")
        } else {
            (IconName::Maximize, "Full Width Content")
        };

        h_flex()
            .id("bolt-markdown-preview-toolbar")
            .gap_1()
            .when_some(self.preview_focus_handle.clone(), |this, focus_handle| {
                this.child(
                    IconButton::new("toggle-buffer-search", search::SEARCH_ICON)
                        .icon_size(IconSize::Small)
                        .style(ButtonStyle::Subtle)
                        .toggle_state(search_deployed)
                        .tooltip(move |_, cx| {
                            Tooltip::for_action_in(
                                "Buffer Search",
                                &buffer_search::Deploy::find(),
                                &focus_handle,
                                cx,
                            )
                        })
                        .on_click({
                            let buffer_search_bar = self.buffer_search_bar.clone();
                            move |_, window, cx| {
                                buffer_search_bar.update(cx, |search_bar, cx| {
                                    search_bar.toggle(&buffer_search::Deploy::find(), window, cx)
                                });
                            }
                        }),
                )
                .child(
                    IconButton::new("toggle-content-width", width_icon)
                        .icon_size(IconSize::Small)
                        .style(ButtonStyle::Subtle)
                        .tooltip(Tooltip::text(width_tooltip))
                        .on_click(move |_, _, cx| {
                            update_settings_file(<dyn Fs>::global(cx), cx, move |settings, _| {
                                settings
                                    .markdown_preview
                                    .get_or_insert_default()
                                    .limit_content_width = Some(full_width);
                            });
                        }),
                )
            })
    }
}
