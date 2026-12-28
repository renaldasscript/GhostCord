use eframe::egui;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use wry::dpi::{PhysicalPosition, PhysicalSize};
use wry::{WebView, WebViewBuilder};

fn bounds(rect: egui::Rect, pixels_per_point: f32) -> wry::Rect {
    wry::Rect {
        position: PhysicalPosition::new(
            (rect.left() * pixels_per_point) as i32,
            (rect.top() * pixels_per_point) as i32,
        )
        .into(),
        size: PhysicalSize::new(
            (rect.width() * pixels_per_point) as u32,
            (rect.height() * pixels_per_point) as u32,
        )
        .into(),
    }
}

/// Which built-in web tab is open.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum WebTab {
    Spotify,
    YouTube,
    TikTok,
}

impl WebTab {
    pub fn url(self) -> &'static str {
        match self {
            Self::Spotify => "https://open.spotify.com/",
            Self::YouTube => "https://music.youtube.com/",
            Self::TikTok => "https://www.tiktok.com/",
        }
    }

    pub fn label(self) -> &'static str {
        match self {
            Self::Spotify => "Spotify",
            Self::YouTube => "YouTube",
            Self::TikTok => "TikTok",
        }
    }
}

/// A generic embedded webview panel (WebView2). Used for Spotify/YouTube tabs
/// inside GhostCord. No token interception.
pub struct WebPanel {
    view: WebView,
    _context: Box<wry::WebContext>,
    failed: Arc<AtomicBool>,
    pub tab: WebTab,
}

impl WebPanel {
    pub fn open(
        frame: &eframe::Frame,
        rect: egui::Rect,
        pixels_per_point: f32,
        tab: WebTab,
    ) -> Result<Self, String> {
        let failed = Arc::new(AtomicBool::new(false));
        let bg = (18, 18, 20, 255);
        let mut context = crate::login_view::page_context();
        let builder = WebViewBuilder::new_with_web_context(&mut context)
            .with_bounds(bounds(rect, pixels_per_point))
            .with_url(tab.url())
            .with_background_color(bg)
            .with_visible(true)
            .with_focused(true)
            .with_navigation_handler(|url: String| {
                url.starts_with("https://") || url.starts_with("http://") || url == "about:blank"
            });

        let view = crate::login_view::build_hidden(builder, frame).map_err(|e| e.to_string())?;
        Ok(Self { view, _context: context, failed, tab })
    }

    pub fn set_bounds(&self, rect: egui::Rect, pixels_per_point: f32) {
        let _ = self.view.set_bounds(bounds(rect, pixels_per_point));
        let _ = self.view.set_visible(true);
    }

    pub fn hide(&self) {
        let _ = self.view.set_visible(false);
    }

    pub fn retire(&self) {
        let _ = self.view.set_visible(false);
    }

    pub fn failed(&self) -> bool {
        self.failed.load(Ordering::Relaxed)
    }
}
