#include "app/ResizeGeometry.h"

#include <QtTest>

using lumina::PixelRect;

class ResizeGeometryTest : public QObject
{
    Q_OBJECT
private slots:
    void widthDragDerivesHeight()
    {
        // 16:9 video, no chrome: dragging the right edge to 1280 must give 720.
        const PixelRect start{100, 100, 100 + 960, 100 + 540};
        const PixelRect target{100, 100, 100 + 1280, 100 + 540};
        const auto out = lumina::fitResize(lumina::EdgeRight, target, 16.0 / 9.0, 0,
                                           start.width(), start.height());
        QCOMPARE(out.width(), 1280);
        QCOMPARE(out.height(), 720);
        QCOMPARE(out.left, 100);
        QCOMPARE(out.top, 100);
    }

    void heightDragDerivesWidth()
    {
        const PixelRect start{0, 0, 960, 540};
        const PixelRect target{0, 0, 960, 900};
        const auto out = lumina::fitResize(lumina::EdgeBottom, target, 16.0 / 9.0, 0,
                                           start.width(), start.height());
        QCOMPARE(out.height(), 900);
        QCOMPARE(out.width(), 1600);
        QCOMPARE(out.top, 0);
    }

    void leftEdgeKeepsRightAnchor()
    {
        const PixelRect target{400, 100, 1000, 640};
        const auto out = lumina::fitResize(lumina::EdgeLeft, target, 16.0 / 9.0, 0, 0, 0);
        QCOMPARE(out.right, 1000);
        QCOMPARE(out.width(), 600);
        QCOMPARE(out.height(), 338); // 600 / 1.7777 = 337.5 -> 338
    }

    void topEdgeKeepsBottomAnchor()
    {
        const PixelRect target{0, 200, 960, 740};
        const auto out = lumina::fitResize(lumina::EdgeTop, target, 16.0 / 9.0, 0, 0, 0);
        QCOMPARE(out.bottom, 740);
        QCOMPARE(out.height(), 540);
        QCOMPARE(out.width(), 960);
    }

    void portraitVideoLocksPortrait()
    {
        // 9:16 phone video: dragging the right edge to 400 must give 711 height.
        const PixelRect target{0, 0, 400, 300};
        const auto out = lumina::fitResize(lumina::EdgeRight, target, 720.0 / 1280.0, 0, 0, 0);
        QCOMPARE(out.width(), 400);
        QCOMPARE(out.height(), 711);
    }

    void dockedTitleBarIsExcludedFromAspect()
    {
        // A 32 px docked title bar must not be counted as video.
        const PixelRect target{0, 0, 1280, 720 + 32};
        const auto out = lumina::fitResize(lumina::EdgeRight, target, 16.0 / 9.0, 32, 0, 0);
        QCOMPARE(out.height(), 720 + 32);
    }

    void minimumSizeIsEnforced()
    {
        const PixelRect target{0, 0, 40, 40};
        const auto out = lumina::fitResize(lumina::EdgeBottomRight, target, 16.0 / 9.0, 0, 40, 40);
        QVERIFY(out.width() >= lumina::kMinimumWidth);
        QVERIFY(out.height() >= lumina::kMinimumHeight);
    }

    void aspectLockDoesNotDriftAcrossTenDrags()
    {
        // AC-S1-3: ten random resizes must not accumulate error.
        double aspect = 1920.0 / 1080.0;
        PixelRect rect{0, 0, 1920, 1080};
        const int widths[] = {700, 1500, 900, 320, 2400, 1100, 640, 3840, 500, 1280};
        for (int i = 0; i < 10; ++i) {
            const int width = widths[i];
            PixelRect candidate{rect.left, rect.top, rect.left + width, rect.top + rect.height()};
            rect = lumina::fitResize(i % 2 ? lumina::EdgeRight : lumina::EdgeBottom,
                                     candidate, aspect, 0, rect.width(), rect.height());
            const double actual = static_cast<double>(rect.width()) / rect.height();
            QVERIFY2(qAbs(actual - aspect) < 0.004,
                     qPrintable(QStringLiteral("drag %1: %2x%3 aspect %4")
                                    .arg(i).arg(rect.width()).arg(rect.height()).arg(actual)));
            aspect = 1920.0 / 1080.0;
        }
    }

    void zeroAspectLeavesRectangleAlone()
    {
        const PixelRect target{10, 20, 300, 400};
        const auto out = lumina::fitResize(lumina::EdgeRight, target, 0.0, 0, 0, 0);
        QCOMPARE(out.left, target.left);
        QCOMPARE(out.right, target.right);
        QCOMPARE(out.top, target.top);
        QCOMPARE(out.bottom, target.bottom);
    }
};

QTEST_GUILESS_MAIN(ResizeGeometryTest)
#include "tst_resizegeometry.moc"