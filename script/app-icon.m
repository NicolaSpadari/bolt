/* The icon of the app: Bolt's, Lucide's `bolt`, light gray on a dark gray tile. Makes the pictures `iconutil` wants.
 * Usage: app-icon lucide.ttf OUT.iconset */
#import <AppKit/AppKit.h>

static NSColor *color(int rgb) { return [NSColor colorWithSRGBRed:(rgb >> 16) / 255.0 green:(rgb >> 8 & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1]; }

int main(int argc, char **argv) {
  @autoreleasepool {
    if (argc < 3) return 1;
    CGDataProviderRef file = CGDataProviderCreateWithFilename(argv[1]);
    CGFontRef face = file ? CGFontCreateWithDataProvider(file) : NULL;
    if (!face) { fprintf(stderr, "can't read %s\n", argv[1]); return 1; }
    CTFontRef font = CTFontCreateWithGraphicsFont(face, 560, NULL, NULL);
    UniChar bolt = 0xe58c;
    CGGlyph glyph;
    if (!CTFontGetGlyphsForCharacters(font, &bolt, &glyph, 1)) { fprintf(stderr, "no bolt in the font\n"); return 1; }
    CGPathRef shape = CTFontCreatePathForGlyph(font, glyph, NULL);
    CGRect box = CGPathGetBoundingBox(shape);
    NSString *out = @(argv[2]);
    [NSFileManager.defaultManager createDirectoryAtPath:out withIntermediateDirectories:YES attributes:nil error:nil];
    for (int size = 16; size <= 512; size *= 2) for (int scale = 1; scale <= 2; scale++) {
      int px = size * scale;
      NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
      rep = [rep bitmapImageRepByRetaggingWithColorSpace:NSColorSpace.sRGBColorSpace];
      NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
      CGContextRef c = NSGraphicsContext.currentContext.CGContext;
      /* Apple's grid: a tile of 824 in the middle of 1024. */
      CGContextScaleCTM(c, px / 1024.0, px / 1024.0);
      NSBezierPath *tile = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(100, 100, 824, 824) xRadius:185 yRadius:185];
      [[[NSGradient alloc] initWithStartingColor:color(0x353b45) endingColor:color(0x0f1115)] drawInBezierPath:tile angle:-90];
      CGContextSaveGState(c);
      [tile addClip];
      [[[NSGradient alloc] initWithStartingColor:[NSColor colorWithWhite:1 alpha:0.1] endingColor:[NSColor colorWithWhite:1 alpha:0]] drawInRect:NSMakeRect(100, 512, 824, 412) angle:-90];
      CGContextRestoreGState(c);
      CGContextTranslateCTM(c, 512 - CGRectGetMidX(box), 512 - CGRectGetMidY(box));
      CGContextAddPath(c, shape);
      [color(0xacb2be) setFill];
      CGContextFillPath(c);
      NSString *name = [NSString stringWithFormat:@"icon_%dx%d%@.png", size, size, scale == 2 ? @"@2x" : @""];
      [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[out stringByAppendingPathComponent:name] atomically:YES];
    }
  }
  return 0;
}
