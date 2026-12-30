// Public iOS 27 ScreenCaptureKit declarations for building with the 26.5 SDK.
// Only the OS framework implements these APIs. Never capture without its picker.
#pragma once
#import <Foundation/Foundation.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreGraphics/CoreGraphics.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, SCShareableContentStyle) { SCShareableContentStyleDisplay = 2 };
typedef NS_ENUM(NSInteger, SCStreamOutputType) { SCStreamOutputTypeScreen = 0 };
typedef NS_ENUM(NSInteger, SCFrameStatus) {
    SCFrameStatusComplete = 0, SCFrameStatusIdle = 1, SCFrameStatusBlank = 2,
    SCFrameStatusSuspended = 3, SCFrameStatusStarted = 4, SCFrameStatusStopped = 5
};
typedef NSString *SCStreamFrameInfo NS_TYPED_EXTENSIBLE_ENUM;
extern SCStreamFrameInfo const SCStreamFrameInfoStatus;
@class SCStream, SCContentSharingPicker;
__attribute__((swift_attr("@Sendable"))) @interface SCContentFilter : NSObject
@property(nonatomic, readonly) SCShareableContentStyle style;
@property(nonatomic, readonly) CGRect contentRect;
@property(nonatomic, readonly) float pointPixelScale;
@end

@protocol SCContentSharingPickerObserver <NSObject>
- (void)contentSharingPickerStartDidFailWithError:(NSError *)error NS_SWIFT_NAME(contentSharingPickerStartDidFailWithError(_:));
- (void)contentSharingPicker:(SCContentSharingPicker *)picker didCancelForStream:(SCStream *_Nullable)stream NS_SWIFT_NAME(contentSharingPicker(_:didCancelFor:));
- (void)contentSharingPicker:(SCContentSharingPicker *)picker didUpdateWithFilter:(SCContentFilter *)filter forStream:(SCStream *_Nullable)stream NS_SWIFT_NAME(contentSharingPicker(_:didUpdateWith:for:));
@end
@interface SCContentSharingPickerConfiguration : NSObject
@property(nonatomic) BOOL showsMicrophoneControl;
@end
@interface SCContentSharingPicker : NSObject
@property(class, readonly) SCContentSharingPicker *sharedPicker NS_SWIFT_NAME(shared);
@property(nonatomic, readonly, getter=isAvailable) BOOL available;
@property(nonatomic, getter=isActive) BOOL active;
@property(nonatomic, copy) SCContentSharingPickerConfiguration *defaultConfiguration;
- (void)addObserver:(id<SCContentSharingPickerObserver>)observer NS_SWIFT_NAME(add(_:));
- (void)removeObserver:(id<SCContentSharingPickerObserver>)observer NS_SWIFT_NAME(remove(_:));
- (void)presentPickerUsingContentStyle:(SCShareableContentStyle)style NS_SWIFT_NAME(present(using:));
@end

@protocol SCStreamOutput <NSObject>
- (void)stream:(SCStream *)stream didOutputSampleBuffer:(CMSampleBufferRef)sample ofType:(SCStreamOutputType)type NS_SWIFT_NAME(stream(_:didOutputSampleBuffer:of:));
@end
@protocol SCStreamDelegate <NSObject>
- (void)stream:(SCStream *)stream didStopWithError:(NSError *)error NS_SWIFT_NAME(stream(_:didStopWithError:));
@end
@interface SCStreamConfiguration : NSObject
@property(nonatomic) size_t width, height;
@property(nonatomic) BOOL capturesAudio;
@end
@interface SCStream : NSObject
@property(nonatomic, readonly, getter=isCapturing) BOOL capturing;
- (instancetype)initWithFilter:(SCContentFilter *)filter configuration:(SCStreamConfiguration *)configuration delegate:(id<SCStreamDelegate> _Nullable)delegate;
- (BOOL)addStreamOutput:(id<SCStreamOutput>)output type:(SCStreamOutputType)type sampleHandlerQueue:(dispatch_queue_t)queue error:(NSError **)error NS_SWIFT_NAME(addStreamOutput(_:type:sampleHandlerQueue:));
- (void)startCaptureWithCompletionHandler:(void (^)(NSError *_Nullable))handler;
- (void)stopCaptureWithCompletionHandler:(void (^)(NSError *_Nullable))handler;
@end
NS_ASSUME_NONNULL_END
