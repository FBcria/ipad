#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>

typedef struct __IOHIDEvent *IOHIDEventRef;
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;
typedef double IOHIDFloat;
typedef uint32_t IOHIDEventField;

enum {
    kIOHIDEventTypeKeyboard   = 3,
    kIOHIDEventTypeDigitizer  = 11,
    kIOHIDEventTypeMouse      = 17,
};

enum { kIOHIDDigitizerTransducerTypeFinger = 2 };

enum {
    kIOHIDDigitizerEventRange     = 0x00000001,
    kIOHIDDigitizerEventTouch     = 0x00000002,
    kIOHIDDigitizerEventPosition  = 0x00000004,
    kIOHIDDigitizerEventStart     = 0x00000020,
    kIOHIDDigitizerEventCancel    = 0x00000010,
};

#define kIOHIDEventFieldDigitizer (kIOHIDEventTypeDigitizer << 16)
enum {
    kIOHIDEventFieldDigitizerX = kIOHIDEventFieldDigitizer | 0,
    kIOHIDEventFieldDigitizerY,
    kIOHIDEventFieldDigitizerZ,
    kIOHIDEventFieldDigitizerButtonMask,
    kIOHIDEventFieldDigitizerType,
    kIOHIDEventFieldDigitizerIndex,
    kIOHIDEventFieldDigitizerIdentity,
    kIOHIDEventFieldDigitizerEventMask,
    kIOHIDEventFieldDigitizerRange,
    kIOHIDEventFieldDigitizerTouch,
    kIOHIDEventFieldDigitizerPressure,
    kIOHIDEventFieldDigitizerAuxiliaryPressure,
    kIOHIDEventFieldDigitizerTwist,
    kIOHIDEventFieldDigitizerRotation,
    kIOHIDEventFieldDigitizerIsDisplayIntegrated,
    kIOHIDEventFieldDigitizerCollection,
};

enum { kIOHIDEventSystemClientTypeMonitor = 1 };

IOHIDEventSystemClientRef IOHIDEventSystemClientCreateWithType(CFAllocatorRef allocator, int type, CFDictionaryRef properties);
void IOHIDEventSystemClientDispatchEvent(IOHIDEventSystemClientRef client, IOHIDEventRef event);
void IOHIDEventSystemClientScheduleWithRunLoop(IOHIDEventSystemClientRef client, CFRunLoopRef runloop, CFStringRef mode);
void IOHIDEventSystemClientRegisterEventCallback(IOHIDEventSystemClientRef client, void *callback, void *target, void *refcon);

IOHIDEventRef IOHIDEventCreateDigitizerEvent(CFAllocatorRef allocator, uint64_t timestamp, uint32_t type,
                                             uint32_t index, uint32_t identity, uint32_t eventMask,
                                             uint32_t buttonMask, IOHIDFloat x, IOHIDFloat y, IOHIDFloat z,
                                             IOHIDFloat tipPressure, IOHIDFloat twist, boolean_t range,
                                             boolean_t isDisplayIntegrated, uint32_t options);
IOHIDEventRef IOHIDEventCreateDigitizerFingerEvent(CFAllocatorRef allocator, uint64_t timestamp,
                                                   uint32_t index, uint32_t identity, uint32_t eventMask,
                                                   uint32_t buttonMask, IOHIDFloat x, IOHIDFloat y, IOHIDFloat z,
                                                   IOHIDFloat tipPressure, IOHIDFloat twist, boolean_t range,
                                                   boolean_t isDisplayIntegrated, uint32_t options);
void IOHIDEventAppendEvent(IOHIDEventRef parent, IOHIDEventRef child);
void IOHIDEventSetIntegerValue(IOHIDEventRef event, IOHIDEventField field, int value);
void IOHIDEventSetFloatValue(IOHIDEventRef event, IOHIDEventField field, IOHIDFloat value);
void IOHIDEventSetSenderID(IOHIDEventRef event, uint64_t senderID);
IOHIDEventRef IOHIDEventCreateCopy(CFAllocatorRef allocator, IOHIDEventRef event);

int32_t SBSProcessIDForDisplayIdentifier(CFStringRef identifier);
int32_t SBSLaunchApplicationWithIdentifier(CFStringRef identifier, Boolean suspended);
