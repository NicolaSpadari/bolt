/* Files dragged in from the Finder, which `pkg/ui` doesn't take: its view gets the methods for it, and what they hear waits here until the
 * loop asks. One word on the pipe of the menus is enough for all the moves since the last time. Also files dragged out, and those that
 * another app has copied. */
#import <AppKit/AppKit.h>
#import <QuartzCore/CAMetalLayer.h>
#include <objc/runtime.h>

enum { DRAGGED = -5 };
enum { AWAY, OVER, DROPPED, BACK };

void bolt_tell(int what);

static bool told;
static int phase = AWAY;
static NSPoint place;
static NSString *window_title = @"";
static NSArray<NSString *> *paths = nil;
static NSEvent *pressed;

static NSArray<NSString *> *files_on(NSPasteboard *board) {
  NSMutableArray *all = [NSMutableArray new];
  for (NSURL *url in [board readObjectsForClasses:@[ NSURL.class ] options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}]) [all addObject:url.path];
  return all;
}

@interface BoltDragSource : NSObject <NSDraggingSource>
@end

@implementation BoltDragSource
- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
  return context == NSDraggingContextOutsideApplication ? NSDragOperationCopy : NSDragOperationCopy | NSDragOperationMove;
}

/* The view that took the press never hears of its end. */
- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)at operation:(NSDragOperation)operation {
  NSEvent *down = pressed;
  pressed = nil;
  if (!down.window) return;
  NSEvent *up = [NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(-10, -10) modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime
                               windowNumber:down.windowNumber context:nil eventNumber:down.eventNumber clickCount:1 pressure:0];
  [NSApp postEvent:up atStart:NO];
}
@end

static BoltDragSource *source;

static void say(id<NSDraggingInfo> info, NSView *view, int now) {
  phase = now;
  if (info) {
    place = [view convertPoint:info.draggingLocation fromView:nil];
    window_title = view.window.title;
  }
  if (told) return;
  told = true;
  bolt_tell(DRAGGED);
}

static NSDragOperation entered(NSView *self, SEL name, id<NSDraggingInfo> info) {
  paths = files_on(info.draggingPasteboard);
  if (!paths.count) return NSDragOperationNone;
  say(info, self, OVER);
  return info.draggingSource && info.draggingSource == source ? NSDragOperationMove : NSDragOperationCopy;
}

static NSDragOperation updated(NSView *self, SEL name, id<NSDraggingInfo> info) {
  if (!paths.count) return NSDragOperationNone;
  say(info, self, OVER);
  return info.draggingSource && info.draggingSource == source ? NSDragOperationMove : NSDragOperationCopy;
}

static void exited(NSView *self, SEL name, id<NSDraggingInfo> info) { say(nil, self, AWAY); }

static BOOL performed(NSView *self, SEL name, id<NSDraggingInfo> info) {
  if (!paths.count) return NO;
  say(info, self, info.draggingSource && info.draggingSource == source ? BACK : DROPPED);
  return YES;
}

static void welcome(NSView *view, Class kind) {
  if ([view isKindOfClass:kind]) {
    [view registerForDraggedTypes:@[ NSPasteboardTypeFileURL ]];
    /* The loop draws at each event, more often than the screen shows: waiting for the screen each time, the wheel falls behind. */
    ((CAMetalLayer *)view.layer).displaySyncEnabled = NO;
  }
  for (NSView *inner in view.subviews) welcome(inner, kind);
}

/* Every window from when it first has the keyboard. */
void bolt_take_drops(void) {
  static bool done;
  Class kind = objc_getClass("UiMetalView");
  if (done || !kind) return;
  done = true;
  [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown handler:^NSEvent *(NSEvent *event) { pressed = event; return event; }];
  class_addMethod(kind, @selector(draggingEntered:), (IMP)entered, "Q@:@");
  class_addMethod(kind, @selector(draggingUpdated:), (IMP)updated, "Q@:@");
  class_addMethod(kind, @selector(draggingExited:), (IMP)exited, "v@:@");
  class_addMethod(kind, @selector(performDragOperation:), (IMP)performed, "c@:@");
  for (NSWindow *window in NSApp.windows) welcome(window.contentView, kind);
  [NSNotificationCenter.defaultCenter addObserverForName:NSWindowDidBecomeKeyNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
    welcome(((NSWindow *)note.object).contentView, kind);
  }];
}

/* What the drag is doing now, and where in its window. */
int bolt_drag(float *at, size_t room) {
  told = false;
  if (room >= 2) { at[0] = (float)place.x; at[1] = (float)place.y; }
  return phase;
}

static size_t put(NSString *text, uint8_t *out, size_t room) {
  NSData *bytes = [text dataUsingEncoding:NSUTF8StringEncoding];
  if (!bytes || bytes.length > room) return 0;
  memcpy(out, bytes.bytes, bytes.length);
  return bytes.length;
}

/* The files that another app has copied; nothing after the last. They are read again with the first. */
size_t bolt_copied_file(size_t i, uint8_t *out, size_t room) {
  static NSArray<NSString *> *copied;
  if (i == 0) copied = files_on(NSPasteboard.generalPasteboard);
  return i < copied.count ? put(copied[i], out, room) : 0;
}

/* Goes on with a drag that has left the window. The paths have a zero byte between them. */
void bolt_drag_out(const uint8_t *bytes, size_t len) {
  NSView *view = pressed.window.contentView;
  if (!view) return;
  if (!source) source = [BoltDragSource new];
  NSString *all = [[NSString alloc] initWithBytes:bytes length:len encoding:NSUTF8StringEncoding];
  NSPoint at = [view convertPoint:pressed.locationInWindow fromView:nil];
  NSMutableArray *items = [NSMutableArray new];
  for (NSString *path in [all componentsSeparatedByString:@"\0"]) {
    if (!path.length) continue;
    NSDraggingItem *item = [[NSDraggingItem alloc] initWithPasteboardWriter:[NSURL fileURLWithPath:path]];
    item.draggingFrame = NSMakeRect(at.x - 16, at.y - 16, 32, 32);
    /* Only the icons that show are looked for. */
    item.imageComponentsProvider = ^NSArray<NSDraggingImageComponent *> * {
      NSDraggingImageComponent *icon = [NSDraggingImageComponent draggingImageComponentWithKey:NSDraggingImageComponentIconKey];
      icon.contents = [NSWorkspace.sharedWorkspace iconForFile:path];
      icon.frame = NSMakeRect(0, 0, 32, 32);
      return @[ icon ];
    };
    [items addObject:item];
  }
  if (items.count) [view beginDraggingSessionWithItems:items event:pressed source:source];
}

/* The title of the window first, then the files; nothing after the last. */
size_t bolt_drag_name(size_t i, uint8_t *out, size_t room) {
  return i > paths.count ? 0 : put(i == 0 ? window_title : paths[i - 1], out, room);
}
