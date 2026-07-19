# maniau

## Setup

Xcode プロジェクトは [XcodeGen](https://github.com/yonaskolb/XcodeGen) で `project.yml` から生成する。`.xcodeproj` はリポジトリにコミットしない（`project.yml` が正）ため、チェックアウト後は必ず生成すること。

```bash
brew install xcodegen
xcodegen generate
```

生成後、`Maniau.xcodeproj` を Xcode で開く、または `xcodebuild` でビルドできる。
