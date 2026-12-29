package com.audreyRetournayDiet.femSante.features.calendar.add

import android.os.Bundle
import android.view.View
import android.widget.ArrayAdapter
import android.widget.AutoCompleteTextView
import android.widget.TextView
import androidx.core.view.isVisible
import androidx.core.widget.addTextChangedListener
import androidx.fragment.app.Fragment
import androidx.fragment.app.activityViewModels
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.audreyRetournayDiet.femSante.R
import com.audreyRetournayDiet.femSante.room.type.BristolType
import com.audreyRetournayDiet.femSante.room.type.PainZone
import com.audreyRetournayDiet.femSante.viewmodels.calendar.EntryViewModel
import com.google.android.material.bottomsheet.BottomSheetDialog
import com.google.android.material.button.MaterialButton
import com.google.android.material.button.MaterialButtonToggleGroup
import com.google.android.material.chip.ChipGroup
import com.google.android.material.materialswitch.MaterialSwitch
import com.google.android.material.slider.Slider
import com.google.android.material.textfield.TextInputEditText
import com.google.android.material.textfield.TextInputLayout
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.launch
import timber.log.Timber

/**
 * Onglet « Corps & douleur » : douleur **par zone** via la carte du corps, plus nausée, transit
 * (constipation / diarrhée avec type de selles de Bristol) et notes libres. On touche une zone →
 * une **modale (BottomSheet)** propose le réglage d'intensité (1–10) ; la carte reste visible
 * au-dessus et se colore en direct. La douleur globale est dérivée par le ViewModel (max des zones).
 */
@AndroidEntryPoint
class SymptomsFragment : Fragment(R.layout.fragment_symptom) {

    private val viewModel: EntryViewModel by activityViewModels()

    /** Intensité par défaut proposée quand on touche une zone encore vierge. */
    private val defaultIntensity = 5

    /**
     * Vrai pendant que l'UI se synchronise depuis le ViewModel : les changements programmatiques
     * (chips, liste) ne doivent pas être renvoyés au ViewModel, sous peine d'écraser les données
     * chargées en édition avec des champs pas encore restaurés.
     */
    private var isApplyingState = false

    /** Types de Bristol actuellement proposés dans la liste (selon le choix constipation / diarrhée). */
    private var stoolOptions: List<BristolType> = emptyList()
    private var selectedStool: BristolType = BristolType.NON_RENSEIGNE

    /** Widgets des symptômes hors douleur (nausée, transit, notes). */
    private class ExtrasViews(
        val switchNausea: MaterialSwitch,
        val chipGroupTransit: ChipGroup,
        val layoutStool: TextInputLayout,
        val dropdownStool: AutoCompleteTextView,
        val etOthers: TextInputEditText
    )

    override fun onViewCreated(view: View, savedInstanceState: Bundle?) {
        super.onViewCreated(view, savedInstanceState)

        val bodyMap = view.findViewById<BodyPainMapView>(R.id.bodyPainMap)
        val toggle = view.findViewById<MaterialButtonToggleGroup>(R.id.toggleFaceBack)
        val extras = ExtrasViews(
            switchNausea = view.findViewById(R.id.switchNausea),
            chipGroupTransit = view.findViewById(R.id.chipGroupTransit),
            layoutStool = view.findViewById(R.id.layoutStoolType),
            dropdownStool = view.findViewById(R.id.dropdownStoolType),
            etOthers = view.findViewById(R.id.etOthersSymptoms)
        )

        toggle.check(R.id.btnFace)

        bodyMap.onChanged = { map -> viewModel.updatePainByZone(map) }
        bodyMap.onZoneSelected = { zone -> showIntensitySheet(bodyMap, zone) }

        toggle.addOnButtonCheckedListener { _, checkedId, isChecked ->
            if (isChecked) bodyMap.showBack = (checkedId == R.id.btnBack)
        }

        setupExtras(extras)
        observeState(bodyMap, extras)
    }

    /** Modale d'intensité pour la zone touchée. Le réglage colore la carte en direct. */
    private fun showIntensitySheet(bodyMap: BodyPainMapView, zone: PainZone) {
        val sheet = BottomSheetDialog(requireContext())
        val content = layoutInflater.inflate(R.layout.bottom_sheet_pain_intensity, null)
        val tvZone = content.findViewById<TextView>(R.id.tvZoneName)
        val slider = content.findViewById<Slider>(R.id.sliderIntensity)
        val btnRemove = content.findViewById<MaterialButton>(R.id.btnRemoveZone)
        val btnValidate = content.findViewById<MaterialButton>(R.id.btnValidate)

        // Zone vierge -> intensité par défaut, colorée immédiatement (feedback).
        val current = bodyMap.intensityOf(zone)
        val level = if (current in 1..10) current else defaultIntensity
        if (current !in 1..10) bodyMap.setIntensity(zone, level)

        tvZone.text = zoneLabel(zone)
        slider.value = level.toFloat()

        slider.addOnChangeListener { _, value, fromUser ->
            if (fromUser) bodyMap.setIntensity(zone, value.toInt())
        }
        btnRemove.setOnClickListener {
            bodyMap.setIntensity(zone, 0)
            sheet.dismiss()
        }
        btnValidate.setOnClickListener { sheet.dismiss() }
        sheet.setOnDismissListener { bodyMap.clearSelection() }

        sheet.setContentView(content)
        sheet.show()
    }

    private fun setupExtras(v: ExtrasViews) {
        fun push() {
            if (isApplyingState) return
            viewModel.updateSymptomExtras(
                nausea = v.switchNausea.isChecked,
                // Sélection unique : constipation et diarrhée s'excluent, aucun choix = rien à signaler.
                constipation = v.chipGroupTransit.checkedChipId == R.id.chipConstipation,
                diarrhea = v.chipGroupTransit.checkedChipId == R.id.chipDiarrhea,
                stoolType = selectedStool,
                notes = v.etOthers.text?.toString()
            )
        }

        v.switchNausea.setOnCheckedChangeListener { _, _ -> push() }
        v.chipGroupTransit.setOnCheckedStateChangeListener { _, _ -> push() }
        v.dropdownStool.setOnItemClickListener { parent, _, position, _ ->
            // Par le texte plutôt que la position : l'adaptateur peut être filtré. « Non précisé » ne
            // correspond à aucun type, d'où NON_RENSEIGNE.
            val chosen = parent.getItemAtPosition(position) as? String
            selectedStool = stoolOptions.firstOrNull { it.displayName == chosen } ?: BristolType.NON_RENSEIGNE
            push()
        }
        v.etOthers.addTextChangedListener {
            if (v.etOthers.hasFocus()) push()
        }
    }

    /** Synchronise l'UI depuis le ViewModel (préchargement en édition, cohérence d'état). */
    private fun observeState(bodyMap: BodyPainMapView, v: ExtrasViews) {
        viewLifecycleOwner.lifecycleScope.launch {
            viewLifecycleOwner.repeatOnLifecycle(Lifecycle.State.STARTED) {
                viewModel.symptomState.collect { state ->
                    Timber.v("Sync UI : zones=${state.painByZone}, nausée=${state.hasNausea}")
                    isApplyingState = true
                    try {
                        bodyMap.setPainByZone(state.painByZone)
                        if (v.switchNausea.isChecked != state.hasNausea) v.switchNausea.isChecked = state.hasNausea
                        when {
                            state.hasConstipation -> v.chipGroupTransit.check(R.id.chipConstipation)
                            state.hasDiarrhea -> v.chipGroupTransit.check(R.id.chipDiarrhea)
                            else -> v.chipGroupTransit.clearCheck()
                        }

                        // La liste de types de Bristol suit le choix ; masquée si aucun.
                        val options = BristolType.typesFor(state.hasConstipation, state.hasDiarrhea)
                        v.layoutStool.isVisible = options.isNotEmpty()
                        if (options != stoolOptions) {
                            stoolOptions = options
                            val items = listOf(getString(R.string.symptom_stool_type_unspecified)) +
                                options.map { it.displayName.orEmpty() }
                            v.dropdownStool.setAdapter(
                                ArrayAdapter(requireContext(), android.R.layout.simple_dropdown_item_1line, items)
                            )
                        }
                        selectedStool = state.bristolType
                        v.dropdownStool.setText(
                            if (state.bristolType in options) state.bristolType.displayName.orEmpty() else "",
                            false
                        )

                        if (v.etOthers.text?.toString() != state.others) v.etOthers.setText(state.others)
                    } finally {
                        isApplyingState = false
                    }
                }
            }
        }
    }

    private fun zoneLabel(zone: PainZone): String = when (zone) {
        PainZone.BASSIN -> "Bassin"
        PainZone.LOMBAIRES -> "Lombaires"
        PainZone.SEINS -> "Seins"
        PainZone.TETE -> "Tête"
        PainZone.ABDOMEN -> "Abdomen"
        PainZone.BRAS -> "Bras"
        PainZone.CUISSES -> "Cuisses"
        PainZone.HAUT_DOS -> "Haut du dos"
        PainZone.JAMBES -> "Jambes"
        PainZone.AUTRE -> "Autre"
    }
}
