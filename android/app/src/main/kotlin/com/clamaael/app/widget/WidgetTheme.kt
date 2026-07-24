package com.clamaael.app.widget

import android.graphics.Color
import com.clamaael.app.R

/** Visual styling for one Widget Store theme, applied to the native RemoteViews. */
data class WidgetTheme(
    val backgroundRes: Int,
    val verseColor: Int,
    val referenceColor: Int,
    val logoColor: Int,
)

/**
 * Mirrors the themes offered in the Flutter Widget Store
 * (`lib/features/widget_store/models/widget_theme.dart`). Keep the `id`
 * keys in sync with `vdd:widget_theme`'s saved values.
 */
object WidgetThemes {
    private val GOLD = Color.parseColor("#C9A84C")
    private val WHITE = Color.WHITE
    private val DARK_BROWN = Color.parseColor("#4A3624")
    private val BLACK = Color.parseColor("#2C1810")

    val byId: Map<String, WidgetTheme> = mapOf(
        "clasico" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_clasico,
            verseColor = WHITE,
            referenceColor = GOLD,
            logoColor = WHITE,
        ),
        "cielo_nocturno" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_cielo_nocturno,
            verseColor = WHITE,
            referenceColor = GOLD,
            logoColor = WHITE,
        ),
        "amanecer" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_amanecer,
            verseColor = WHITE,
            referenceColor = WHITE,
            logoColor = WHITE,
        ),
        "acuarela" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_acuarela,
            verseColor = DARK_BROWN,
            referenceColor = DARK_BROWN,
            logoColor = DARK_BROWN,
        ),
        "dorado_sagrado" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_dorado_sagrado,
            verseColor = GOLD,
            referenceColor = GOLD,
            logoColor = GOLD,
        ),
        "minimalista" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_minimalista,
            verseColor = BLACK,
            referenceColor = BLACK,
            logoColor = BLACK,
        ),
        "transparente" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_transparente,
            verseColor = WHITE,
            referenceColor = WHITE,
            logoColor = WHITE,
        ),
        "jardin" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_jardin,
            verseColor = WHITE,
            referenceColor = WHITE,
            logoColor = WHITE,
        ),
        "amanecer_dorado" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_amanecer_dorado,
            verseColor = WHITE,
            referenceColor = WHITE,
            logoColor = WHITE,
        ),
        "mar_en_calma" to WidgetTheme(
            backgroundRes = R.drawable.widget_bg_mar_en_calma,
            verseColor = WHITE,
            referenceColor = WHITE,
            logoColor = WHITE,
        ),
    )

    fun forId(id: String?): WidgetTheme = byId[id] ?: byId.getValue("clasico")
}
