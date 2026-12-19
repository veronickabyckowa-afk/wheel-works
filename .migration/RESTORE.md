# Восстановление исходной истории Wheel Works

Содержимое каталога — полный исходный Git bundle, разбитый на части из-за ограничения размера загрузки. Включены все исходные коммиты, теги и бинарные ресурсы. SHA-256: `6fc28ea8a5303cb011601c74edc02d8adb8c8694aa549b829a1956085b542f77`.

В Git Bash или Linux/macOS, в корне клона:

```sh
cat .migration/bundle.* > ../WheelWorks.bundle
sha256sum ../WheelWorks.bundle
git clone ../WheelWorks.bundle ../wheel-works-restored
```

Восстановленная папка содержит все файлы текущей версии, а также семь исходных коммитов и шесть тегов. Исходный HEAD: `235eed67ee039809db9dd8f8eb1552328c4c0043`.
