/* What makes a window feel like the others of the Mac and `pkg/ui` lacks: the symbols of the terminal's prompts, the system's italic at the
 * size it is drawn, a window that redraws while its edge is dragged, and the About panel. */
#import <AppKit/AppKit.h>
#import <CoreText/CoreText.h>
#include <Carbon/Carbon.h>
#include <dlfcn.h>
#include <objc/runtime.h>

/* ---- fonts: these stand in for the system's functions, as in smoothing.c ---- */

/* A font of the Mac with the symbols of Nerd Fonts, the one with a cell for each first. */
static NSString *symbols(void) {
  static NSString *name;
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    NSArray<NSString *> *families = CFBridgingRelease(CTFontManagerCopyAvailableFontFamilyNames());
    for (NSString *want in @[ @"Symbols Nerd Font Mono", @"Nerd Font Mono", @"NFM", @"Nerd Font", @"NF" ])
      for (NSString *family in families)
        if ([family hasSuffix:want]) { name = family; return; }
  });
  return name;
}

/* The private areas belong to nobody: the system finds no font for them, and draws a box. */
static bool is_private(CFStringRef text, CFRange range) {
  if (range.length < 1) return false;
  UniChar a = CFStringGetCharacterAtIndex(text, range.location);
  if (a >= 0xE000 && a <= 0xF8FF) return true;
  return CFStringIsSurrogateHighCharacter(a) && a >= 0xDB80;
}

CTFontRef CTFontCreateForString(CTFontRef font, CFStringRef text, CFRange range) {
  static CTFontRef (*real)(CTFontRef, CFStringRef, CFRange);
  if (!real) real = (CTFontRef(*)(CTFontRef, CFStringRef, CFRange))dlsym(RTLD_NEXT, "CTFontCreateForString");
  if (text && is_private(text, range) && symbols()) {
    CTFontRef other = CTFontCreateWithName((__bridge CFStringRef)symbols(), CTFontGetSize(font), NULL);
    if (other) return other;
  }
  return real ? real(font, text, range) : NULL;
}

/* Some fonts have signs of their own in the private areas, such as a box with a question mark where the prompts want a branch: there the symbols
 * win, but over the fonts of our icons. */
CTLineRef CTLineCreateWithAttributedString(CFAttributedStringRef text) {
  static CTLineRef (*real)(CFAttributedStringRef);
  if (!real) real = (CTLineRef(*)(CFAttributedStringRef))dlsym(RTLD_NEXT, "CTLineCreateWithAttributedString");
  if (!text) return real(text);
  CFStringRef s = CFAttributedStringGetString(text);
  CFIndex len = CFStringGetLength(s);
  CFMutableAttributedStringRef other = NULL;
  CFStringInlineBuffer chars;
  CFStringInitInlineBuffer(s, &chars, CFRangeMake(0, len));
  for (CFIndex i = 0; i < len; i++) {
    UniChar c = CFStringGetCharacterFromInlineBuffer(&chars, i);
    if (c < 0xDB80 || c > 0xF8FF) continue;
    CFIndex wide = CFStringIsSurrogateHighCharacter(c) ? 2 : 1;
    if (i + wide > len || !is_private(s, CFRangeMake(i, wide)) || !symbols()) continue;
    CTFontRef font = CFAttributedStringGetAttribute(text, i, kCTFontAttributeName, NULL);
    NSString *family = font ? CFBridgingRelease(CTFontCopyFamilyName(font)) : nil;
    if (!family || [family isEqualToString:@"lucide"] || [family isEqualToString:@"Bolt Icons"] || [family isEqualToString:symbols()]) continue;
    CTFontRef sign = CTFontCreateWithName((__bridge CFStringRef)symbols(), CTFontGetSize(font), NULL);
    if (!sign) continue;
    if (!other) other = CFAttributedStringCreateMutableCopy(NULL, len, text);
    CFAttributedStringSetAttribute(other, CFRangeMake(i, wide), kCTFontAttributeName, sign);
    CFRelease(sign);
    i += wide - 1;
  }
  CTLineRef line = real(other ?: text);
  if (other) CFRelease(other);
  return line;
}

/* The file of the system's italic opens at the size of titles, thin and tight: the system's own descriptor follows the size. */
CFArrayRef CTFontManagerCreateFontDescriptorsFromURL(CFURLRef url) {
  static CFArrayRef (*real)(CFURLRef);
  if (!real) real = (CFArrayRef(*)(CFURLRef))dlsym(RTLD_NEXT, "CTFontManagerCreateFontDescriptorsFromURL");
  if ([((__bridge NSURL *)url).lastPathComponent isEqualToString:@"SFNSItalic.ttf"]) {
    NSFontDescriptor *plain = [NSFont systemFontOfSize:13].fontDescriptor;
    NSFontDescriptor *italic = [plain fontDescriptorWithSymbolicTraits:NSFontDescriptorTraitItalic];
    if (italic) return CFBridgingRetain(@[ italic ]);
  }
  return real ? real(url) : NULL;
}

/* ---- the edge of the window ---- */

enum { LEFT = 1, RIGHT = 2, BOTTOM = 4, TOP = 8 };

/* How far inside and outside of the edge a press resizes, and how long a corner is. Outside there is more than the system takes: what
 * gets to the system stops the app. */
static const CGFloat NEAR = 4, BEYOND = 10, CORNER = 14;

int bolt_edge_at(double x, double y, double w, double h) {
  if (x < -BEYOND || y < -BEYOND || x > w + BEYOND || y > h + BEYOND) return 0;
  int edge = (x <= NEAR ? LEFT : x >= w - NEAR ? RIGHT : 0) | (y <= NEAR ? BOTTOM : y >= h - NEAR ? TOP : 0);
  if (edge & (LEFT | RIGHT)) edge |= y <= CORNER ? BOTTOM : y >= h - CORNER ? TOP : 0;
  if (edge & (BOTTOM | TOP)) edge |= x <= CORNER ? LEFT : x >= w - CORNER ? RIGHT : 0;
  return edge;
}

NSRect bolt_resized(NSRect f, int edge, CGFloat dx, CGFloat dy, NSSize least, NSSize most) {
  CGFloat w = f.size.width + (edge & RIGHT ? dx : edge & LEFT ? -dx : 0);
  CGFloat h = f.size.height + (edge & TOP ? dy : edge & BOTTOM ? -dy : 0);
  w = MIN(MAX(w, least.width), most.width);
  h = MIN(MAX(h, least.height), most.height);
  return NSMakeRect(edge & LEFT ? NSMaxX(f) - w : f.origin.x, edge & BOTTOM ? NSMaxY(f) - h : f.origin.y, w, h);
}

static NSWindow *__weak held;
static NSRect held_from;
static NSPoint held_at;
static int held_edge;

/* The system resizes in a loop of its own, and ours stands still until the button is released. So the press doesn't get there: the
 * frame is set here, move by move, and between two moves the app draws. */
static NSEvent *on_mouse(NSEvent *event) {
  NSWindow *window = held;
  if (event.type == NSEventTypeLeftMouseDown) {
    window = event.window;
    NSEventModifierFlags keys = event.modifierFlags & (NSEventModifierFlagOption | NSEventModifierFlagShift);
    if (!window || event.clickCount > 1 || keys) return event;
    if (!(window.styleMask & NSWindowStyleMaskResizable) || (window.styleMask & NSWindowStyleMaskFullScreen)) return event;
    NSPoint at = event.locationInWindow;
    held_edge = bolt_edge_at(at.x, at.y, window.frame.size.width, window.frame.size.height);
    if (!held_edge) return event;
    held = window;
    held_from = window.frame;
    held_at = [window convertPointToScreen:at];
    if (!window.isKeyWindow) [window makeKeyAndOrderFront:nil];
    return nil;
  }
  if (!window) return event;
  if (event.type == NSEventTypeLeftMouseUp) { held = nil; return nil; }
  NSPoint now = NSEvent.mouseLocation;
  if (event.window) now = [event.window convertPointToScreen:event.locationInWindow];
  NSRect to = bolt_resized(held_from, held_edge, now.x - held_at.x, now.y - held_at.y, window.minSize, window.maxSize);
  NSScreen *screen = window.screen;
  /* As the system does: the title bar never goes under the menu bar. */
  if (screen && (held_edge & TOP) && NSMaxY(to) > NSMaxY(screen.visibleFrame)) to.size.height = MAX(NSMaxY(screen.visibleFrame) - to.origin.y, window.minSize.height);
  if ([window.delegate respondsToSelector:@selector(windowWillResize:toSize:)]) {
    NSSize fit = [window.delegate windowWillResize:window toSize:to.size];
    to = bolt_resized(to, held_edge, 0, 0, fit, fit);
  }
  if (!NSEqualRects(to, window.frame)) [window setFrame:to display:NO];
  return nil;
}

void bolt_hold_edges(void) {
  static id monitor;
  if (monitor) return;
  monitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown | NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp
                                                  handler:^NSEvent *(NSEvent *event) { return on_mouse(event); }];
}

/* ---- text typed by other programs ---- */

/* Text expanders send whole words as one press of the space bar that carries them, and `pkg/ui` goes by the key: it would write a space.
 * Only events made by a program: the space after a dead key carries another sign too. */
static bool carries_text(NSEvent *event) {
  if (event.type != NSEventTypeKeyDown || event.keyCode != kVK_Space || !event.characters.length) return false;
  if (event.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagControl)) return false;
  if (!event.CGEvent || !CGEventGetIntegerValueField(event.CGEvent, kCGEventSourceUnixProcessID)) return false;
  return ![event.characters isEqualToString:@" "] && ![event.characters isEqualToString:@"\u00a0"];
}

static NSView<NSTextInputClient> *typed_into(NSView *view, Class kind) {
  if ([view isKindOfClass:kind]) return (NSView<NSTextInputClient> *)view;
  for (NSView *inner in view.subviews) { NSView<NSTextInputClient> *found = typed_into(inner, kind); if (found) return found; }
  return nil;
}

static NSEvent *(*next_event)(id, SEL, NSEventMask, NSDate *, NSRunLoopMode, BOOL);

static NSEvent *next_typed(id app, SEL name, NSEventMask mask, NSDate *until, NSRunLoopMode mode, BOOL dequeue) {
  NSEvent *event = next_event(app, name, mask, until, mode, dequeue);
  while (dequeue && event && carries_text(event)) {
    NSView<NSTextInputClient> *view = typed_into(event.window.contentView, objc_getClass("UiMetalView"));
    if (!view || event.window.attachedSheet) return event;
    [view insertText:event.characters replacementRange:NSMakeRange(NSNotFound, 0)];
    event = next_event(app, name, mask, NSDate.distantPast, mode, dequeue);
  }
  return event;
}

/* `pkg/ui` takes the keys from the queue by itself, so a monitor of events doesn't see them. */
void bolt_take_typed(void) {
  if (next_event) return;
  Method method = class_getInstanceMethod(NSApplication.class, @selector(nextEventMatchingMask:untilDate:inMode:dequeue:));
  next_event = (void *)method_setImplementation(method, (IMP)next_typed);
}

/* ---- the rest ---- */

/* The pointer goes away while one types, and is back as soon as it moves. */
void bolt_hide_pointer(void) { if (NSApp.isActive) [NSCursor setHiddenUntilMouseMoves:YES]; }

bool bolt_calm(void) { return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion; }

void bolt_about(const uint8_t *version, size_t len) {
  NSString *said = [[NSString alloc] initWithBytes:version length:len encoding:NSUTF8StringEncoding];
  [NSApp activateIgnoringOtherApps:YES];
  [NSApp orderFrontStandardAboutPanelWithOptions:@{
    NSAboutPanelOptionApplicationName : @"Bolt",
    NSAboutPanelOptionApplicationVersion : said,
    NSAboutPanelOptionVersion : @"",
    NSAboutPanelOptionCredits : [[NSAttributedString alloc] initWithString:@"A lightweight IDE for the web, with a focus on Vue and the frontend ecosystem.\n\nAuthor: Nicola Spadari\nMIT License"
                                                                 attributes:@{NSFontAttributeName : [NSFont systemFontOfSize:11], NSForegroundColorAttributeName : NSColor.secondaryLabelColor}],
  }];
}
