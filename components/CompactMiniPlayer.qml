pragma ComponentBehavior: Bound

import QtQuick
import qs.services

MediaBase {
    id: root

    pageWidth: Utils.s(350)
    mediaColorGrad: true

    pageDelegate: CompactPlayerPage {
        id: page

        active: root.active
        currentIndex: root.currentIndex
        pageWidth: root.pageWidth
        showThumbnail: true
    }
}
