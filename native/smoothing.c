/* Text as thick as in the other Mac apps. `pkg/ui` turns the system's font smoothing off before it draws a glyph and has no setting for
 * it: on dark colors, above all on a screen that isn't Retina, everything looks thin. This function stands in for the system's in our
 * program, so that call turns smoothing on. Who has turned it off for the whole Mac (`AppleFontSmoothing` 0) keeps it off. */
#include <CoreGraphics/CoreGraphics.h>
#include <dlfcn.h>

void CGContextSetAllowsFontSmoothing(CGContextRef context, bool allows) {
  static void (*real)(CGContextRef, bool);
  static bool wanted;
  if (!real) {
    Boolean set = false;
    CFIndex level = CFPreferencesGetAppIntegerValue(CFSTR("AppleFontSmoothing"), kCFPreferencesCurrentApplication, &set);
    wanted = !set || level != 0;
    real = (void (*)(CGContextRef, bool))dlsym(RTLD_NEXT, "CGContextSetAllowsFontSmoothing");
  }
  if (!real) return;
  real(context, allows || wanted);
  if (wanted) CGContextSetShouldSmoothFonts(context, true);
}
