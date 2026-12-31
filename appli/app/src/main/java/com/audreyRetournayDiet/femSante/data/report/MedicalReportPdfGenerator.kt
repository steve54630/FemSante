package com.audreyRetournayDiet.femSante.data.report

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import timber.log.Timber
import java.io.File
import java.io.FileOutputStream

/**
 * Dessine le PDF du récap médical à partir d'un [ReportDocument] : les chiffres et les phrases
 * viennent de `:shared` (communs avec iOS), ici on ne fait que la mise en page.
 *
 * Utilise [PdfDocument] natif (aucune dépendance externe). Le rendu est volontairement
 * **sobre et clinique** (noir sur blanc), distinct de la charte « soleil » de l'app : le
 * document est destiné à un professionnel de santé, pas à l'usage quotidien.
 *
 * Aucune interprétation médicale : uniquement la restitution factuelle des saisies.
 * Le fichier est écrit en local ; son partage éventuel reste une action explicite de
 * l'utilisatrice (cf. flux de partage). Rien n'est envoyé au backend.
 */
class MedicalReportPdfGenerator {

    /**
     * Écrit le PDF dans [outputFile] et le retourne. Le dossier parent est créé au besoin.
     */
    fun generate(content: ReportDocument, outputFile: File): File {
        outputFile.parentFile?.mkdirs()

        val document = PdfDocument()
        val writer = PageWriter(document, content.footer)

        drawHeader(writer, content)
        content.sections.forEach { drawSection(writer, it) }
        content.journal?.let { drawJournal(writer, it) }

        writer.finish()

        FileOutputStream(outputFile).use { document.writeTo(it) }
        document.close()
        Timber.i("PDF récap médical généré : ${outputFile.name} (${outputFile.length()} octets)")
        return outputFile
    }

    private fun drawHeader(w: PageWriter, content: ReportDocument) {
        w.text(content.title, titlePaint)
        w.gap(4f)
        w.text(content.periodLine, subtitlePaint)
        w.text(content.generatedLine, subtitlePaint)
        w.gap(16f)
    }

    private fun drawSection(w: PageWriter, section: ReportSection) {
        w.section(section.title)
        section.fields.forEach { field ->
            w.field(field.label, field.value)
            if (field.chartPoints.isNotEmpty()) w.sparkline(field.chartPoints)
        }
        w.gap(14f)
    }

    private fun drawJournal(w: PageWriter, journal: ReportJournal) {
        w.section(journal.title)
        journal.emptyText?.let { w.wrapped(it, valuePaint) }
        journal.days.forEach { drawDay(w, it) }
    }

    private fun drawDay(w: PageWriter, day: ReportJournalDay) {
        // Le transit et les notes ont leurs lignes indentées (le résumé ne passe pas à la ligne).
        val detailLines = day.details.flatMap { wrapLines(it, notesPaint, CONTENT_WIDTH - 16f) }

        // On garde une ligne (date + résumé) solidaire de ses lignes de détail éventuelles.
        w.ensureSpace(LINE_HEIGHT + detailLines.size * NOTE_LINE_HEIGHT + 6f)

        w.text(day.headline, valuePaint)
        detailLines.forEach { w.indentedText(it, notesPaint, 16f) }
        w.gap(6f)
    }

    // --- Word-wrap manuel (mesuré au Paint) ---

    private fun wrapLines(text: String, paint: Paint, maxWidth: Float): List<String> {
        val words = text.split(" ")
        val lines = mutableListOf<String>()
        var current = StringBuilder()
        for (word in words) {
            val candidate = if (current.isEmpty()) word else "$current $word"
            if (paint.measureText(candidate) <= maxWidth) {
                current = StringBuilder(candidate)
            } else {
                if (current.isNotEmpty()) lines.add(current.toString())
                current = StringBuilder(word)
            }
        }
        if (current.isNotEmpty()) lines.add(current.toString())
        return lines
    }

    /**
     * Curseur de dessin gérant la pagination : dépose le texte de haut en bas et ouvre une
     * nouvelle page dès que l'espace manque, avec un pied de page sur chaque feuille.
     */
    private inner class PageWriter(private val document: PdfDocument, private val footer: String) {
        private var pageNumber = 0
        private lateinit var page: PdfDocument.Page
        private lateinit var canvas: Canvas
        private var y = 0f

        init { startNewPage() }

        private fun startNewPage() {
            pageNumber++
            val info = PdfDocument.PageInfo.Builder(PAGE_WIDTH, PAGE_HEIGHT, pageNumber).create()
            page = document.startPage(info)
            canvas = page.canvas
            y = MARGIN_TOP
            drawBrandBand()
        }

        /**
         * Bandeau de marque en pied de page : bande bleue + vague orange (reprise du
         * graphisme de l'app, redessinée nativement) et signature en blanc. Présent sur
         * chaque page.
         */
        private fun drawBrandBand() {
            val width = PAGE_WIDTH.toFloat()
            val bandTop = PAGE_HEIGHT - BAND_HEIGHT

            val wave = Path().apply {
                moveTo(300f, bandTop)
                cubicTo(380f, bandTop, 405f, bandTop - 27f, 470f, bandTop - 27f)
                cubicTo(520f, bandTop - 27f, 545f, bandTop - 13f, width, bandTop - 19f)
                lineTo(width, bandTop)
                close()
            }
            canvas.drawPath(wave, orangePaint)
            canvas.drawRect(0f, bandTop, width, PAGE_HEIGHT.toFloat(), bluePaint)
            canvas.drawText(footer, MARGIN_LEFT, PAGE_HEIGHT - 13f, brandFooterPaint)
        }

        fun ensureSpace(needed: Float) {
            if (y + needed > PAGE_HEIGHT - MARGIN_BOTTOM) {
                document.finishPage(page)
                startNewPage()
            }
        }

        fun gap(height: Float) { y += height }

        /** Une ligne de texte simple (part du bord gauche). */
        fun text(value: String, paint: Paint) {
            ensureSpace(LINE_HEIGHT)
            canvas.drawText(value, MARGIN_LEFT, y, paint)
            y += LINE_HEIGHT
        }

        fun indentedText(value: String, paint: Paint, indent: Float) {
            ensureSpace(NOTE_LINE_HEIGHT)
            canvas.drawText(value, MARGIN_LEFT + indent, y, paint)
            y += NOTE_LINE_HEIGHT
        }

        /** Titre de section avec filet de séparation. */
        fun section(title: String) {
            ensureSpace(LINE_HEIGHT + 18f)
            gap(2f)
            canvas.drawText(title, MARGIN_LEFT, y, sectionPaint)
            y += 6f
            canvas.drawLine(MARGIN_LEFT, y, MARGIN_LEFT + CONTENT_WIDTH, y, rulePaint)
            y += 14f
        }

        /** Couple libellé (gris) → valeur (noir) sur une même ligne. */
        fun field(label: String, value: String) {
            val labelText = "$label : "
            val valueLines = wrapLines(value, valuePaint, CONTENT_WIDTH - LABEL_WIDTH)
            ensureSpace(LINE_HEIGHT.coerceAtLeast(valueLines.size * LINE_HEIGHT))
            canvas.drawText(labelText, MARGIN_LEFT, y, labelPaint)
            valueLines.forEachIndexed { index, line ->
                if (index > 0) { ensureSpace(LINE_HEIGHT) }
                canvas.drawText(line, MARGIN_LEFT + LABEL_WIDTH, y, valuePaint)
                y += LINE_HEIGHT
            }
        }

        fun wrapped(text: String, paint: Paint) {
            wrapLines(text, paint, CONTENT_WIDTH).forEach { line ->
                ensureSpace(LINE_HEIGHT)
                canvas.drawText(line, MARGIN_LEFT, y, paint)
                y += LINE_HEIGHT
            }
        }

        /** Petit graphe (sparkline) d'une mesure : ligne + points d'extrémité. */
        fun sparkline(values: List<Double>) {
            val chartHeight = 46f
            ensureSpace(chartHeight + LINE_HEIGHT + 6f)
            val left = MARGIN_LEFT + 8f
            val right = MARGIN_LEFT + CONTENT_WIDTH
            val top = y
            val bottom = y + chartHeight

            var minV = values.minOrNull()!!
            var maxV = values.maxOrNull()!!
            if (minV == maxV) { minV -= 1.0; maxV += 1.0 }

            fun xAt(i: Int): Float = left + (right - left) * i / (values.size - 1)
            fun yAt(v: Double): Float = bottom - ((v - minV) / (maxV - minV) * (bottom - top)).toFloat()

            canvas.drawLine(left, bottom, right, bottom, sparkGuidePaint)
            val path = Path()
            values.forEachIndexed { i, value ->
                val x = xAt(i); val py = yAt(value)
                if (i == 0) path.moveTo(x, py) else path.lineTo(x, py)
            }
            canvas.drawPath(path, sparkLinePaint)
            canvas.drawCircle(xAt(0), yAt(values.first()), 2.5f, sparkDotPaint)
            canvas.drawCircle(xAt(values.size - 1), yAt(values.last()), 2.5f, sparkDotPaint)

            // Saute une ligne sous le graphe pour ne pas coller au texte suivant.
            y = bottom + LINE_HEIGHT + 6f
        }

        fun finish() { document.finishPage(page) }
    }

    private companion object {
        // A4 en points (72 dpi) : 595 × 842.
        const val PAGE_WIDTH = 595
        const val PAGE_HEIGHT = 842
        const val MARGIN_LEFT = 48f
        const val MARGIN_TOP = 60f
        // Marge basse large : garde le contenu au-dessus du bandeau + de la vague orange.
        const val MARGIN_BOTTOM = 72f
        const val BAND_HEIGHT = 34f
        const val CONTENT_WIDTH = PAGE_WIDTH - 2 * MARGIN_LEFT
        const val LABEL_WIDTH = 220f
        const val LINE_HEIGHT = 18f
        const val NOTE_LINE_HEIGHT = 15f

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK; textSize = 22f; typeface = Typeface.DEFAULT_BOLD
        }
        val subtitlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(90, 90, 90); textSize = 11f
        }
        val sectionPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK; textSize = 14f; typeface = Typeface.DEFAULT_BOLD
        }
        val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(90, 90, 90); textSize = 11f
        }
        val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.BLACK; textSize = 11f
        }
        val notesPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(70, 70, 70); textSize = 10f; typeface = Typeface.create(Typeface.DEFAULT, Typeface.ITALIC)
        }
        val rulePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.rgb(200, 200, 200); strokeWidth = 0.8f
        }
        // Charte "soleil/joie" : bleu et orange de l'app (blue_app / orange_app).
        val bluePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#0085ac") }
        val orangePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#ee9e3d") }
        val brandFooterPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE; textSize = 10f
        }
        // Sparkline des mesures : ligne bleue (blue_app) + repère de base gris clair.
        val sparkLinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE; strokeWidth = 1.4f; color = Color.parseColor("#0085ac")
            strokeCap = Paint.Cap.ROUND; strokeJoin = Paint.Join.ROUND
        }
        val sparkDotPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.FILL; color = Color.parseColor("#0085ac")
        }
        val sparkGuidePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE; strokeWidth = 0.6f; color = Color.rgb(220, 220, 220)
        }
    }
}
