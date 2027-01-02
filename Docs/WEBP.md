# WebP images

WebP is an image format that makes much smaller files than PNG. Mangos2d can load it for sprite sheets and for any
other texture. iOS needs nothing more, but **Android games must include four more libraries**.

## When to use it

Compared with a full-colour PNG file, a WebP file of quality 90:

- is several times smaller;
- loads at least as fast;
- uses the same memory once it's loaded;
- changes the colours a little, which is hard to see. Transparency stays exact.

A PNG file with 256 colours is another way to make files smaller, such as with `pack-sprites --format png8`. It uses
4 times less memory and loads faster, but it can show grain or bands in gradients, such as skies.

## Making WebP files

Install Google's `cwebp` command on your Mac:

```bash
brew install webp
```

- **Sprite sheets:** use `pack-sprites` with `--format webp`. See [Sprite sheets](SPRITE_SHEETS.md).
- **Other images:** convert them one by one, including each `@2x` and `@3x` file:

  ```bash
  cwebp -q 90 -sharp_yuv Sky@2x.png -o Sky@2x.webp
  ```

  Then use the new extension in your game: `SpriteNode(textureAtPath: "Assets/Images/Sky.webp")`.

Neither side of a WebP image can be longer than 16383 pixels.

## Android

Without these libraries, loading a WebP file fails.

1. Build them, with the same NDK as your game:

   ```bash
   git clone --depth 1 --branch v1.6.0 https://github.com/webmproject/libwebp.git
   cmake -S libwebp -B libwebp-build \
       -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
       -DANDROID_ABI=arm64-v8a \
       -DANDROID_PLATFORM=android-24 \
       -DCMAKE_BUILD_TYPE=Release \
       -DBUILD_SHARED_LIBS=ON
   cmake --build libwebp-build --target webp webpdemux libwebpmux
   ```

2. Copy the four `.so` files of `libwebp-build` to the `app/libs/arm64-v8a` folder of your Android project:
   `libwebp.so`, `libwebpdemux.so`, `libwebpmux.so` and `libsharpyuv.so`. They add about 0.5 MB to the app.

3. Check that `app/build.gradle` includes that folder:

   ```groovy
   android {
       sourceSets.main {
           jniLibs.srcDir 'libs'
       }
   }
   ```

4. Include libwebp's license in your game: it's the `COPYING` file of its sources.
