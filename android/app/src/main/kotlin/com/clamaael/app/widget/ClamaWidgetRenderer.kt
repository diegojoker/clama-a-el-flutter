package com.clamaael.app.widget

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.clamaael.app.MainActivity
import com.clamaael.app.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent

enum class WidgetSize { SMALL, MEDIUM, LARGE }

private const val TAG = "ClamaWidget"

/**
 * Builds the [RemoteViews] shared by all three widget sizes: reads the
 * verse/theme saved from Flutter via `HomeWidget.saveWidgetData` (see
 * `lib/data/services/home_widget_service.dart`) and applies the selected
 * [WidgetTheme]. Falls back to a hardcoded verse before the app has ever
 * synced data (fresh install, widget added before first launch) or if that
 * data is blank/malformed — [buildViews] never throws, so a launcher never
 * shows "Can't load widget" over a data hiccup. No mood indicator or
 * "VERSÍCULO DEL DÍA" label — the verse itself gets that space instead (see
 * the Widget Store spec's "80% of the widget" verse area).
 *
 * Every step below logs to `adb logcat -s ClamaWidget` — this is deliberate,
 * temporary diagnostic instrumentation for the "Can't load widget" report on
 * physical devices; trim it back down once that's root-caused.
 */
object ClamaWidgetRenderer {
    private const val DEFAULT_VERSE = "No temas, porque yo estoy contigo"
    private const val DEFAULT_REFERENCE = "Isaías 41:10"

    // These 3 themes use a photographic background baked directly into a
    // dedicated per-size layout (`widget_layout_<id>_<size>.xml`) instead of
    // the generic layout's swappable `widget_bg_image` resource — see
    // `scripts/download_widget_images.sh` for how those drawables get there.
    private val IMAGE_LAYOUT_THEMES = mapOf(
        "jardin" to mapOf(
            WidgetSize.SMALL to R.layout.widget_layout_jardin_small,
            WidgetSize.MEDIUM to R.layout.widget_layout_jardin_medium,
            WidgetSize.LARGE to R.layout.widget_layout_jardin_large,
        ),
        "amanecer_dorado" to mapOf(
            WidgetSize.SMALL to R.layout.widget_layout_amanecer_dorado_small,
            WidgetSize.MEDIUM to R.layout.widget_layout_amanecer_dorado_medium,
            WidgetSize.LARGE to R.layout.widget_layout_amanecer_dorado_large,
        ),
        "mar_en_calma" to mapOf(
            WidgetSize.SMALL to R.layout.widget_layout_mar_en_calma_small,
            WidgetSize.MEDIUM to R.layout.widget_layout_mar_en_calma_medium,
            WidgetSize.LARGE to R.layout.widget_layout_mar_en_calma_large,
        ),
    )

    // "Minimalista" calls for noticeably larger typography than the other
    // themes, per the Widget Store spec.
    private val MINIMALISTA_VERSE_SIZE = mapOf(
        WidgetSize.SMALL to 17f,
        WidgetSize.MEDIUM to 20f,
        WidgetSize.LARGE to 23f,
    )

    private fun describe(raw: String?): String = if (raw == null) "null" else "\"$raw\" (${raw.length} chars)"

    fun buildViews(context: Context, widgetData: SharedPreferences, size: WidgetSize): RemoteViews {
        Log.d(TAG, ">>> buildViews START size=$size, prefs file=${widgetData.all.keys}")
        return try {
            val views = buildViewsOrThrow(context, widgetData, size)
            Log.d(TAG, "<<< buildViews SUCCESS size=$size")
            views
        } catch (e: Exception) {
            Log.e(TAG, "<<< buildViews EXCEPTION size=$size — falling back to hardcoded defaults", e)
            buildFallbackViews(context, size)
        }
    }

    private fun layoutResFor(size: WidgetSize, themeId: String?): Int {
        IMAGE_LAYOUT_THEMES[themeId]?.let {
            val res = it.getValue(size)
            Log.d(TAG, "layoutResFor: themeId=\"$themeId\" size=$size -> dedicated image layout (resId=$res)")
            return res
        }
        val res = when (size) {
            WidgetSize.SMALL -> R.layout.widget_small
            WidgetSize.MEDIUM -> R.layout.widget_medium
            WidgetSize.LARGE -> R.layout.widget_large
        }
        Log.d(TAG, "layoutResFor: themeId=\"$themeId\" size=$size -> generic layout (resId=$res)")
        return res
    }

    private fun buildViewsOrThrow(context: Context, widgetData: SharedPreferences, size: WidgetSize): RemoteViews {
        val rawThemeId = widgetData.getString("widget_theme", null)
        val rawVerse = widgetData.getString("verse_text", null)
        val rawReference = widgetData.getString("verse_reference", null)
        Log.d(TAG, "SharedPreferences read: widget_theme = ${describe(rawThemeId)}")
        Log.d(TAG, "SharedPreferences read: verse_text = ${describe(rawVerse)}")
        Log.d(TAG, "SharedPreferences read: verse_reference = ${describe(rawReference)}")

        // Themes unlocked for 24h by watching a rewarded ad (see
        // lib/data/services/app_storage_service.dart's temp-unlock map and
        // WidgetPreviewPage) push their expiration here alongside the theme
        // id itself — "0" (or absent) means no restriction, a real theme was
        // either free or permanently purchased. This check has to live here,
        // not just in Flutter: the widget redraws on Android's own periodic
        // schedule even while the app is closed, so relying on the app being
        // opened again to notice the expiry and re-sync would leave a
        // temp-unlocked theme rendering indefinitely past its 24h window.
        val tempUnlockExpiresAt = widgetData.getString("temp_unlock_expires_at", null)?.toLongOrNull() ?: 0L
        val themeId = if (tempUnlockExpiresAt > 0L && System.currentTimeMillis() > tempUnlockExpiresAt) {
            Log.d(TAG, "temp_unlock_expires_at=$tempUnlockExpiresAt has passed — falling back to clasico instead of ${describe(rawThemeId)}")
            "clasico"
        } else {
            rawThemeId
        }

        val views = RemoteViews(context.packageName, layoutResFor(size, themeId))

        val theme = WidgetThemes.forId(themeId)
        val verse = rawVerse?.takeIf { it.isNotBlank() } ?: DEFAULT_VERSE
        val reference = rawReference?.takeIf { it.isNotBlank() } ?: DEFAULT_REFERENCE
        if (rawVerse.isNullOrBlank()) Log.d(TAG, "verse_text was null/blank -> using DEFAULT_VERSE")
        if (rawReference.isNullOrBlank()) Log.d(TAG, "verse_reference was null/blank -> using DEFAULT_REFERENCE")

        views.setImageViewResource(R.id.widget_bg_image, theme.backgroundRes)
        // Transparente has no fill to dim over — every other theme keeps the
        // scrim so photographic backgrounds (Jardín, Amanecer, Mar en Calma)
        // stay legible under the verse text.
        views.setViewVisibility(R.id.widget_bg_overlay, if (themeId == "transparente") View.GONE else View.VISIBLE)
        views.setTextViewText(R.id.widget_verse, verse)
        views.setTextColor(R.id.widget_verse, theme.verseColor)
        views.setTextViewText(R.id.widget_reference, reference)
        views.setTextColor(R.id.widget_reference, theme.referenceColor)

        MINIMALISTA_VERSE_SIZE[size]?.let { verseSize ->
            if (themeId == "minimalista") {
                views.setTextViewTextSize(R.id.widget_verse, TypedValue.COMPLEX_UNIT_SP, verseSize)
            }
        }

        views.setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        Log.d(TAG, "buildViewsOrThrow: RemoteViews built OK for themeId=\"$themeId\" size=$size")

        return views
    }

    /** Minimal, hardcoded-safe render used when [buildViewsOrThrow] throws for any reason. */
    private fun buildFallbackViews(context: Context, size: WidgetSize): RemoteViews {
        Log.d(TAG, "buildFallbackViews START size=$size")
        val views = RemoteViews(context.packageName, layoutResFor(size, null))
        val theme = WidgetThemes.forId(null)

        views.setImageViewResource(R.id.widget_bg_image, theme.backgroundRes)
        views.setViewVisibility(R.id.widget_bg_overlay, View.VISIBLE)
        views.setTextViewText(R.id.widget_verse, DEFAULT_VERSE)
        views.setTextColor(R.id.widget_verse, theme.verseColor)
        views.setTextViewText(R.id.widget_reference, DEFAULT_REFERENCE)
        views.setTextColor(R.id.widget_reference, theme.referenceColor)

        views.setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        Log.d(TAG, "buildFallbackViews DONE size=$size")

        return views
    }
}
