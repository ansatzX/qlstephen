# Swift 版本说明

这是 QuickLookStephen 的 Swift 重新实现版本。

## 主要改进

### 1. 文件预览逻辑优化

- **文本文件**：一律预览，不再有额外的过滤逻辑
- **二进制文件**：根据类型尝试预览，并使用适当的缩略图标签

### 2. 代码结构

- `FileAttributes.swift` - 文件类型检测，使用 `/usr/bin/file` 命令
- `ThumbnailGenerator.swift` - 缩略图生成和标签管理
- `GeneratePreview.swift` - 主预览和缩略图生成入口
- `QuickLookStephen-Bridging-Header.h` - Swift 与 Objective-C 互操作桥接头文件

### 3. 核心变化

在原来的 Objective-C 版本中，只有检测为文本的文件才会被预览。在这个 Swift 版本中：

1. 所有文本文件都会被预览（保持原有功能）
2. 二进制文件也会尝试预览，并显示其 MIME 类型的缩略图标签

## 构建

使用 `make` 命令构建 Release 版本：

```bash
make
```

Debug 版本：

```bash
make debug
```

安装：

```bash
make install
```

## 系统要求

- macOS 10.10+
- Xcode 10.0+
- Swift 5.0+
