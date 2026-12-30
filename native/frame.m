/* Where the windows stand on the screens, which `pkg/ui` tells of but keeps no memory of: one that fills the screen still knows how it was before, and
 * one that comes back never stands where no screen is any more. All on the main thread. */
#import <AppKit/AppKit.h>
#include <objc/runtime.h>

enum { FRAMED = -6 };
static char before;

void bolt_tell(int what);

/* The loop hears when a window starts or stops filling the screen. */
void bolt_watch_frames(void) {
  static bool on;
  if (on) return;
  on = true;
  NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
  [center addObserverForName:NSWindowWillEnterFullScreenNotification object:nil queue:nil usingBlock:^(NSNotification *n) {
    NSWindow *window = n.object;
    objc_setAssociatedObject(window, &before, [NSValue valueWithRect:window.frame], OBJC_ASSOCIATION_RETAIN);
  }];
  for (NSNotificationName name in @[ NSWindowDidEnterFullScreenNotification, NSWindowDidExitFullScreenNotification ])
    [center addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *n) { bolt_tell(FRAMED); }];
}

/* The window whose corner is at `at`: 0 there is none, 1 `at` becomes its frame, 2 it fills the screen and `at` becomes the frame it had before. */
int bolt_frame(float *at, size_t n) {
  if (n < 4) return 0;
  for (NSWindow *window in NSApp.windows) {
    NSRect f = window.frame;
    if ((float)f.origin.x != at[0] || (float)f.origin.y != at[1] || !(window.styleMask & NSWindowStyleMaskTitled) || !window.visible) continue;
    bool full = (window.styleMask & NSWindowStyleMaskFullScreen) != 0;
    if (full) f = [objc_getAssociatedObject(window, &before) rectValue];
    at[0] = f.origin.x; at[1] = f.origin.y; at[2] = f.size.width; at[3] = f.size.height;
    return full ? 2 : 1;
  }
  return 0;
}

/* Brings a frame wholly inside of `screen`, smaller if it must. */
NSRect bolt_inside(NSRect f, NSRect screen) {
  f.size.width = MIN(f.size.width, screen.size.width);
  f.size.height = MIN(f.size.height, screen.size.height);
  f.origin.x = MIN(MAX(f.origin.x, NSMinX(screen)), NSMaxX(screen) - f.size.width);
  f.origin.y = MIN(MAX(f.origin.y, NSMinY(screen)), NSMaxY(screen) - f.size.height);
  return f;
}

/* A frame that the screens show whole, also across two of them, stays as it is; else it goes inside the one it is most on, or the first. False when
 * there is no screen. */
bool bolt_fit(float *at, size_t n) {
  if (n < 4) return false;
  NSRect f = NSMakeRect(at[0], at[1], at[2], at[3]);
  NSScreen *best = NSScreen.screens.firstObject;
  CGFloat most = 0, seen = 0;
  for (NSScreen *screen in NSScreen.screens) {
    NSRect shared = NSIntersectionRect(f, screen.visibleFrame);
    seen += shared.size.width * shared.size.height;
    if (shared.size.width * shared.size.height > most) { most = shared.size.width * shared.size.height; best = screen; }
  }
  if (!best) return false;
  if (seen >= f.size.width * f.size.height - 1) return true;
  f = bolt_inside(f, best.visibleFrame);
  at[0] = f.origin.x; at[1] = f.origin.y; at[2] = f.size.width; at[3] = f.size.height;
  return true;
}
