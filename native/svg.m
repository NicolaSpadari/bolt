/* An SVG drawn by macOS, which knows what `pkg/svg` doesn't: masks, clips, words. Any thread can call it. */
#import <AppKit/AppKit.h>

static NSImage *image_of(const uint8_t *bytes, size_t n) {
  NSImage *image = [[NSImage alloc] initWithData:[NSData dataWithBytesNoCopy:(void *)bytes length:n freeWhenDone:NO]];
  return image.size.width > 0 && image.size.height > 0 ? image : nil;
}

/* How large it says it is, in points. */
bool bolt_svg_size(const uint8_t *bytes, size_t n, float *size, size_t room) {
  @autoreleasepool {
    NSImage *image = image_of(bytes, n);
    if (!image || room < 2) return false;
    size[0] = (float)image.size.width;
    size[1] = (float)image.size.height;
    return true;
  }
}

/* Fills `out` with `w` by `h` pixels: red, green, blue and alpha, with the colors not multiplied by it. */
bool bolt_svg_draw(const uint8_t *bytes, size_t n, uint32_t w, uint32_t h, uint8_t *out, size_t room) {
  @autoreleasepool {
    NSImage *image = image_of(bytes, n);
    if (!image || room != (size_t)w * h * 4) return false;
    memset(out, 0, room);
    CGColorSpaceRef colors = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(out, w, h, 8, (size_t)w * 4, colors, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colors);
    if (!context) return false;
    NSGraphicsContext *before = NSGraphicsContext.currentContext;
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:context flipped:NO];
    [image drawInRect:NSMakeRect(0, 0, w, h)];
    NSGraphicsContext.currentContext = before;
    CGContextRelease(context);
    for (size_t i = 0; i < room; i += 4) {
      unsigned a = out[i + 3];
      if (a == 0 || a == 255) continue;
      for (int k = 0; k < 3; k++) out[i + k] = (uint8_t)MIN(255u, (out[i + k] * 255u + a / 2) / a);
    }
    return true;
  }
}
