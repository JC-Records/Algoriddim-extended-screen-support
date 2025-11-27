//
// DJDeckRenderer.h (Internal API Reference – documented by community)
//

@interface DJDeckRenderer : NSObject

// Current composition pipeline used for deck UI
- (UIImage *)renderCompositeFrameWithSize:(CGSize)size
                           includeWaveform:(BOOL)waveform
                           includeMetadata:(BOOL)metadata
                                   includeVU:(BOOL)vu;

// Outputs raw waveform buffer for custom renderers
- (float *)waveformBufferForDeck:(NSInteger)deck length:(NSUInteger *)length;

// Provides BPM, key, sync, looping state etc.
- (NSDictionary *)deckState:(NSInteger)deck;

@end
