/* What pkg/ui does not offer on macOS: our items in the menu bar, the panel that picks a file or a folder, and bringing a window to
 * the front; what the Finder, the Dock and links ask to open; where the app's own files are. All of it runs on the main thread. A choice waits here and one byte on `wake_fd` tells the loop to come and take it. */
#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <Quartz/Quartz.h>
#include <objc/runtime.h>
#include <unistd.h>

enum { ROOM = 64, NAMED = -4, OPENED = -3, PICKED = -2, NOTHING = -1 };

static int wake_fd = -1;
static int waiting[ROOM];
static int count = 0;
static NSString *picked = nil;
static NSMutableArray<NSString *> *opened = nil;

static void tell(int what) {
  if (count == ROOM) return;
  waiting[count++] = what;
  char byte = 1;
  if (wake_fd >= 0) (void)!write(wake_fd, &byte, 1);
}

/* For drop.m. */
void bolt_tell(int what) { tell(what); }

/* The keys are shown only while the menu is open: with it closed they go to the window, which knows what has the keyboard. */
@interface BoltMenu : NSObject <NSMenuDelegate>
@end

@implementation BoltMenu
- (void)chosen:(NSMenuItem *)item { tell((int)item.tag); }
- (void)menuWillOpen:(NSMenu *)menu {
  for (NSMenuItem *item in menu.itemArray) {
    NSArray *keys = item.representedObject;
    if (item.target != self || !keys) continue;
    item.keyEquivalent = keys[0];
    item.keyEquivalentModifierMask = [keys[1] unsignedIntegerValue];
  }
}
- (void)menuDidClose:(NSMenu *)menu {
  for (NSMenuItem *item in menu.itemArray) if (item.target == self) item.keyEquivalent = @"";
}
@end

static BoltMenu *owner = nil;

static NSString *text(const uint8_t *s, size_t n) {
  return [[NSString alloc] initWithBytes:s length:n encoding:NSUTF8StringEncoding] ?: @"";
}

/* A key held down repeats, instead of offering accents: text comes through the system's input methods. */
void bolt_repeat_keys(void) { [NSUserDefaults.standardUserDefaults registerDefaults:@{@"ApplePressAndHoldEnabled": @NO}]; }

void bolt_menu_start(int fd) {
  wake_fd = fd;
  if (!owner) owner = [BoltMenu new];
  /* What the app was started with has come before the pipe. */
  char byte = 1;
  if (count > 0) (void)!write(wake_fd, &byte, 1);
}

/* Takes our items out, to put them again with other keys. */
void bolt_menu_clear(void) {
  NSMenu *bar = NSApp.mainMenu;
  for (NSInteger i = bar.numberOfItems - 1; i >= 0; i--) {
    NSMenu *menu = [bar itemAtIndex:i].submenu;
    for (NSInteger k = menu.numberOfItems - 1; k >= 0; k--) {
      NSMenuItem *item = [menu itemAtIndex:k];
      if (item.target == owner || [item.representedObject isEqual:@"line"]) [menu removeItemAtIndex:k];
    }
    if (menu.delegate == owner && menu.numberOfItems == 0) [bar removeItemAtIndex:i];
  }
}

/* `at` is where the menu goes in the bar when there is none with that name. An empty title is a line. `mods`: 1 cmd, 2 shift, 4 opt, 8 ctrl. */
void bolt_menu_add(const uint8_t *menu_name, size_t menu_len, int at, const uint8_t *title, size_t title_len, const uint8_t *key, size_t key_len, int mods, int tag) {
  NSMenu *bar = NSApp.mainMenu;
  NSString *name = text(menu_name, menu_len);
  NSMenu *menu = nil;
  for (NSMenuItem *item in bar.itemArray) if ([item.submenu.title isEqualToString:name]) menu = item.submenu;
  if (at == 0) menu = [bar itemAtIndex:0].submenu;
  if (!menu) {
    menu = [[NSMenu alloc] initWithTitle:name];
    NSMenuItem *item = [NSMenuItem new];
    item.submenu = menu;
    [bar insertItem:item atIndex:MIN(at, bar.numberOfItems)];
  }
  menu.delegate = owner;
  if (title_len == 0) {
    NSMenuItem *line = [NSMenuItem separatorItem];
    line.representedObject = @"line";
    if (at == 0) [menu insertItem:line atIndex:0]; else [menu addItem:line];
    return;
  }
  NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:text(title, title_len) action:@selector(chosen:) keyEquivalent:@""];
  item.target = owner;
  item.tag = tag;
  NSUInteger mask = (mods & 1 ? NSEventModifierFlagCommand : 0) | (mods & 2 ? NSEventModifierFlagShift : 0) |
                    (mods & 4 ? NSEventModifierFlagOption : 0) | (mods & 8 ? NSEventModifierFlagControl : 0);
  if (key_len > 0) item.representedObject = @[ text(key, key_len), @(mask) ];
  /* The first menu is the app's own: ours come before its items. */
  if (at == 0) [menu insertItem:item atIndex:0]; else [menu addItem:item];
}

/* The next choice: the tag of an item, -2 when something was picked, -3 when something is to be opened, -4 when the panel for a name closed, -5 when files are dragged in from the Finder, -1 for nothing. */
int bolt_menu_take(void) {
  if (count == 0) return NOTHING;
  int first = waiting[0];
  count--;
  memmove(waiting, waiting + 1, (size_t)count * sizeof(int));
  return first;
}

void bolt_pick(bool files) {
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.canChooseDirectories = YES;
  panel.canChooseFiles = files;
  panel.canCreateDirectories = YES;
  panel.showsHiddenFiles = NO;
  [panel beginWithCompletionHandler:^(NSModalResponse answer) {
    if (answer != NSModalResponseOK) return;
    picked = panel.URL.path;
    tell(PICKED);
  }];
}

void bolt_pick_name(const uint8_t *name, size_t name_len, const uint8_t *dir, size_t dir_len) {
  NSSavePanel *panel = [NSSavePanel savePanel];
  panel.nameFieldStringValue = text(name, name_len);
  panel.extensionHidden = NO;
  if (dir_len > 0) panel.directoryURL = [NSURL fileURLWithPath:text(dir, dir_len)];
  [panel beginWithCompletionHandler:^(NSModalResponse answer) {
    picked = answer == NSModalResponseOK ? panel.URL.path : @"";
    tell(NAMED);
  }];
}

size_t bolt_picked(uint8_t *out, size_t room) {
  NSData *bytes = [picked dataUsingEncoding:NSUTF8StringEncoding];
  if (!bytes || bytes.length > room) return 0;
  memcpy(out, bytes.bytes, bytes.length);
  return bytes.length;
}

void bolt_raise(const uint8_t *title, size_t len) {
  NSString *name = text(title, len);
  for (NSWindow *window in NSApp.windows) if ([window.title isEqualToString:name]) { [window makeKeyAndOrderFront:nil]; return; }
}

/* Files and folders come as their paths, links as they are. */
static void open_urls(id self, SEL name, NSApplication *app, NSArray<NSURL *> *urls) {
  if (!opened) opened = [NSMutableArray new];
  for (NSURL *url in urls) [opened addObject:url.isFileURL ? url.path : url.absoluteString];
  tell(OPENED);
}

/* The application's delegate is pkg/ui's, which has no method for this: it is added before the application starts. */
void bolt_take_urls(void) {
  Class delegate = objc_getClass("UiAppDelegate");
  if (delegate) class_addMethod(delegate, @selector(application:openURLs:), (IMP)open_urls, "v@:@@");
}

/* The next one to open; nothing when there are no more. One too long is left out. */
size_t bolt_opened(uint8_t *out, size_t room) {
  while (opened.count > 0) {
    NSData *bytes = [opened[0] dataUsingEncoding:NSUTF8StringEncoding];
    [opened removeObjectAtIndex:0];
    if (!bytes || bytes.length == 0 || bytes.length > room) continue;
    memcpy(out, bytes.bytes, bytes.length);
    return bytes.length;
  }
  return 0;
}

/* The folder of the app's own files, when it runs from a bundle. */
size_t bolt_resources(uint8_t *out, size_t room) {
  if (!NSBundle.mainBundle.bundleIdentifier) return 0;
  NSData *bytes = [NSBundle.mainBundle.resourcePath dataUsingEncoding:NSUTF8StringEncoding];
  if (!bytes || bytes.length > room) return 0;
  memcpy(out, bytes.bytes, bytes.length);
  return bytes.length;
}

/* What the key at `code` writes with Option, and with Shift too if asked, on the keyboard of now. Text comes without the keys that were held: this is how a
 * command on such a key is told from a character. */
size_t bolt_sign(int code, int shift, uint8_t *out, size_t room) {
  TISInputSourceRef source = TISCopyCurrentKeyboardLayoutInputSource();
  if (!source) return 0;
  CFDataRef data = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData);
  UniChar chars[4];
  UniCharCount n = 0;
  UInt32 dead = 0;
  if (data) UCKeyTranslate((const UCKeyboardLayout *)CFDataGetBytePtr(data), (UInt16)code, kUCKeyActionDown, (((shift ? shiftKey : 0) | optionKey) >> 8) & 0xFF, LMGetKbdType(), kUCKeyTranslateNoDeadKeysMask, &dead, 4, &n, chars);
  NSData *said = [[NSString stringWithCharacters:chars length:n] dataUsingEncoding:NSUTF8StringEncoding];
  CFRelease(source);
  if (said.length > room) return 0;
  memcpy(out, said.bytes, said.length);
  return said.length;
}

/* The panel of the Finder's space bar, on one file. Asked again for the same file, it goes away. */
@interface BoltLook : NSObject <QLPreviewPanelDataSource>
@property(strong) NSURL *file;
@end

@implementation BoltLook
- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel { return self.file ? 1 : 0; }
- (id<QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)index { return self.file; }
@end

void bolt_look(const uint8_t *path, size_t len) {
  static BoltLook *source;
  if (!source) source = [BoltLook new];
  NSURL *file = [NSURL fileURLWithPath:text(path, len)];
  QLPreviewPanel *panel = [QLPreviewPanel sharedPreviewPanel];
  if (panel.visible && [source.file isEqual:file]) { [panel orderOut:nil]; return; }
  source.file = file;
  panel.dataSource = source;
  [panel reloadData];
  [panel makeKeyAndOrderFront:nil];
}

/* Starts the app again as soon as this process is gone. */
void bolt_restart(void) {
  NSMutableArray *args = [NSMutableArray arrayWithObjects:@"-c", @"while kill -0 \"$0\" 2>/dev/null; do sleep 0.05; done; exec \"$@\"",
                          [NSString stringWithFormat:@"%d", getpid()], nil];
  if (NSBundle.mainBundle.bundleIdentifier) [args addObjectsFromArray:@[@"/usr/bin/open", @"-n", NSBundle.mainBundle.bundlePath]];
  else { [args addObject:NSBundle.mainBundle.executablePath]; NSArray *own = NSProcessInfo.processInfo.arguments; [args addObjectsFromArray:[own subarrayWithRange:NSMakeRange(1, own.count - 1)]]; }
  [NSTask launchedTaskWithLaunchPath:@"/bin/sh" arguments:args];
}
