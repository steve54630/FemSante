package com.audreyRetournayDiet.femSante.features.calendar.view

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import androidx.lifecycle.lifecycleScope
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.audreyRetournayDiet.femSante.R
import com.audreyRetournayDiet.femSante.data.report.MedicalReportSharer
import com.audreyRetournayDiet.femSante.shared.viewers.PdfPageAdapter
import com.audreyRetournayDiet.femSante.shared.viewers.renderPdfPages
import com.google.android.material.button.MaterialButton
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import timber.log.Timber
import java.io.File

/**
 * Aperçu du récap médical avant de le partager ou de l'enregistrer. Rien ne sort de l'appli tant
 * que l'utilisatrice n'a pas touché l'un des deux boutons.
 *
 * Pas de FLAG_SECURE, contrairement aux contenus de l'appli ([com.audreyRetournayDiet.femSante.shared.viewers.PdfActivity]) :
 * ce sont les propres données de l'utilisatrice.
 */
class ReportPreviewActivity : AppCompatActivity() {

    private lateinit var file: File

    /** Sélecteur d'emplacement système (SAF) pour enregistrer le PDF sur l'appareil. */
    private val saveDocumentLauncher = registerForActivityResult(
        ActivityResultContracts.CreateDocument("application/pdf")
    ) { uri -> onSaveLocationPicked(uri) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_report_preview)

        val path = intent.getStringExtra(EXTRA_FILE)
        file = File(path.orEmpty())
        if (path == null || !file.exists()) {
            // Le cache a pu être vidé par le système pendant que l'appli était en arrière-plan.
            Timber.e("Aperçu du récap : PDF introuvable")
            showError()
            finish()
            return
        }

        findViewById<MaterialButton>(R.id.btnShareReport).setOnClickListener {
            MedicalReportSharer.share(this, file)
        }
        findViewById<MaterialButton>(R.id.btnSaveReport).setOnClickListener {
            saveDocumentLauncher.launch(file.name)
        }

        val pages = findViewById<RecyclerView>(R.id.reportPages)
        pages.layoutManager = LinearLayoutManager(this)
        lifecycleScope.launch {
            try {
                val width = resources.displayMetrics.widthPixels
                pages.adapter = PdfPageAdapter(withContext(Dispatchers.IO) { renderPdfPages(file, width) })
            } catch (e: Exception) {
                Timber.e(e, "Échec de l'aperçu du récap")
                showError()
            }
        }
    }

    /** Copie le PDF vers l'emplacement choisi par l'utilisatrice (ou ignore si annulé). */
    private fun onSaveLocationPicked(uri: Uri?) {
        if (uri == null) return
        try {
            contentResolver.openOutputStream(uri)?.use { out ->
                file.inputStream().use { it.copyTo(out) }
            }
            Toast.makeText(this, R.string.report_saved, Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            Timber.e(e, "Échec enregistrement du récap médical")
            showError()
        }
    }

    private fun showError() = Toast.makeText(this, R.string.report_error, Toast.LENGTH_SHORT).show()

    companion object {
        private const val EXTRA_FILE = "REPORT_FILE"

        fun intent(context: Context, file: File): Intent =
            Intent(context, ReportPreviewActivity::class.java).putExtra(EXTRA_FILE, file.absolutePath)
    }
}
