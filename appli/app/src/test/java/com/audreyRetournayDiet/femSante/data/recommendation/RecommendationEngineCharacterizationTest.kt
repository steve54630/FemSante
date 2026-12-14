package com.audreyRetournayDiet.femSante.data.recommendation

import com.audreyRetournayDiet.femSante.room.dto.DailyEntryFull
import com.audreyRetournayDiet.femSante.room.entity.ContextStateEntity
import com.audreyRetournayDiet.femSante.room.entity.DailyEntryEntity
import com.audreyRetournayDiet.femSante.room.entity.GeneralStateEntity
import com.audreyRetournayDiet.femSante.room.entity.PsychologicalStateEntity
import com.audreyRetournayDiet.femSante.room.entity.SymptomStateEntity
import com.audreyRetournayDiet.femSante.room.type.DayQuality
import com.audreyRetournayDiet.femSante.room.type.DifficultyCause
import com.audreyRetournayDiet.femSante.room.type.PainZone
import com.audreyRetournayDiet.femSante.room.type.PhysicalActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Tests de caractérisation du moteur de recommandation : ils figent le comportement actuel
 * (y compris ses particularités) avant l'extraction vers `:shared`. Les assertions doivent rester
 * identiques après le portage ; seul l'assistant [entry] change, pour produire le type d'entrée
 * du moteur.
 */
class RecommendationEngineCharacterizationTest {

    /**
     * Construit une saisie du journal. `pain` et `quality` à `null` simulent un sous-état absent
     * (état général, état psychologique) ; `activity` à `null` simule l'absence de contexte.
     */
    private fun entry(
        pain: Int? = 0,
        zones: List<PainZone> = emptyList(),
        painByZone: Map<PainZone, Int> = emptyMap(),
        nausea: Boolean = false,
        quality: DayQuality? = DayQuality.MOYENNE,
        causes: List<DifficultyCause> = emptyList(),
        emotionallyDifficult: Boolean = false,
        activity: PhysicalActivity? = null
    ) = DailyEntryFull(
        dailyEntry = DailyEntryEntity(userId = "u", date = 0L),
        generalState = pain?.let { GeneralStateEntity(entryId = 0L, painLevel = it) },
        psychologicalState = quality?.let {
            PsychologicalStateEntity(
                entryId = 0L,
                dayQuality = it,
                difficultyCauses = causes,
                isEmotionallyDifficultDay = emotionallyDifficult
            )
        },
        symptomsState = SymptomStateEntity(
            entryId = 0L,
            localizedPains = zones,
            hasNausea = nausea,
            painByZone = painByZone
        ),
        contextState = activity?.let { ContextStateEntity(entryId = 0L, physicalActivity = it) }
    ).toJournalSnapshot()

    private fun content(type: ContentType, id: String) = ContentRef(type, id)

    @Test
    fun `la nausee produit le tag digestif`() {
        val pdf = content(ContentType.PDF, "digestif.pdf")
        val catalog = mapOf(pdf to setOf<JournalTag>(JournalTag.Digestif))

        val avec = RecommendationEngine.recommend(entry(nausea = true), catalog)
        assertEquals(listOf(pdf), avec.map { it.content })
        assertEquals(1, avec.first().matchingTagCount)

        // Sans nausée, la saisie reste non vide (qualité du jour) : le contenu à 0 est exclu.
        val sans = RecommendationEngine.recommend(entry(nausea = false), catalog)
        assertTrue(sans.isEmpty())
    }

    @Test
    fun `les causes de difficulte produisent des tags cause`() {
        val stress = content(ContentType.VIDEO, "stress")
        val colere = content(ContentType.VIDEO, "colere")
        val catalog = mapOf(
            stress to setOf<JournalTag>(JournalTag.Cause(DifficultyCause.STRESS)),
            colere to setOf<JournalTag>(JournalTag.Cause(DifficultyCause.COLERE))
        )

        val result = RecommendationEngine.recommend(
            entry(causes = listOf(DifficultyCause.STRESS)),
            catalog
        )

        assertEquals(listOf(stress), result.map { it.content })
        assertEquals(1, result.first().matchingTagCount)
    }

    @Test
    fun `l'activite physique produit un tag activite et son absence n'en produit pas`() {
        val sport = content(ContentType.VIDEO, "sport")
        val repos = content(ContentType.AUDIO, "repos")
        val catalog = mapOf(
            sport to setOf<JournalTag>(JournalTag.Activity(PhysicalActivity.SPORT)),
            repos to setOf<JournalTag>(JournalTag.Activity(PhysicalActivity.REPOS))
        )

        val avec = RecommendationEngine.recommend(entry(activity = PhysicalActivity.SPORT), catalog)
        assertEquals(listOf(sport), avec.map { it.content })

        val sans = RecommendationEngine.recommend(entry(activity = null), catalog)
        assertTrue(sans.isEmpty())
    }

    @Test
    fun `isEmotionallyDifficultDay vrai produit le tag emotionnellement difficile, faux par defaut`() {
        val soutien = content(ContentType.AUDIO, "soutien")
        val catalog = mapOf(soutien to setOf<JournalTag>(JournalTag.EmotionallementDifficile))

        val vrai = RecommendationEngine.recommend(entry(emotionallyDifficult = true), catalog)
        assertEquals(listOf(soutien), vrai.map { it.content })
        assertEquals(1, vrai.first().matchingTagCount)

        // Valeur par défaut (faux) : aucun tag émotionnel, contenu exclu.
        val defaut = RecommendationEngine.recommend(entry(), catalog)
        assertTrue(defaut.isEmpty())
    }

    @Test
    fun `le poids d'une zone suit les seuils d'intensite 1-3 puis 4-6 puis 7-10`() {
        val zones = mapOf(
            PainZone.BASSIN to 1,
            PainZone.LOMBAIRES to 3,
            PainZone.SEINS to 4,
            PainZone.TETE to 6,
            PainZone.ABDOMEN to 7,
            PainZone.BRAS to 10
        )
        val catalog = zones.keys.associate {
            content(ContentType.PDF, it.name) to setOf<JournalTag>(JournalTag.Zone(it))
        }

        val result = RecommendationEngine.recommend(entry(pain = 0, painByZone = zones), catalog)
        val countById = result.associate { it.content.id to it.matchingTagCount }

        assertEquals(1, countById.getValue("BASSIN"))
        assertEquals(1, countById.getValue("LOMBAIRES"))
        assertEquals(2, countById.getValue("SEINS"))
        assertEquals(2, countById.getValue("TETE"))
        assertEquals(3, countById.getValue("ABDOMEN"))
        assertEquals(3, countById.getValue("BRAS"))
    }

    @Test
    fun `une zone sans intensite pese 1`() {
        val bassin = content(ContentType.PDF, "bassin")
        val catalog = mapOf(bassin to setOf<JournalTag>(JournalTag.Zone(PainZone.BASSIN)))

        val result = RecommendationEngine.recommend(entry(zones = listOf(PainZone.BASSIN)), catalog)

        assertEquals(1, result.single().matchingTagCount)
    }

    @Test
    fun `les zones des deux sources sont reunies`() {
        val bassin = content(ContentType.PDF, "bassin")
        val lombaires = content(ContentType.PDF, "lombaires")
        val catalog = mapOf(
            bassin to setOf<JournalTag>(JournalTag.Zone(PainZone.BASSIN)),
            lombaires to setOf<JournalTag>(JournalTag.Zone(PainZone.LOMBAIRES))
        )

        val result = RecommendationEngine.recommend(
            entry(zones = listOf(PainZone.BASSIN), painByZone = mapOf(PainZone.LOMBAIRES to 8)),
            catalog
        )

        val countById = result.associate { it.content.id to it.matchingTagCount }
        assertEquals(1, countById.getValue("bassin"))
        assertEquals(3, countById.getValue("lombaires"))
    }

    @Test
    fun `le mode SOS commence a la douleur 6 et pas a 5`() {
        val sos = content(ContentType.AUDIO, "sos")
        val bassin = content(ContentType.VIDEO, "bassin")
        val catalog = mapOf(
            sos to setOf(JournalTag.Sos, JournalTag.Zone(PainZone.BASSIN)),
            bassin to setOf<JournalTag>(JournalTag.Zone(PainZone.BASSIN))
        )

        val hors = RecommendationEngine.recommend(entry(pain = 5, zones = listOf(PainZone.BASSIN)), catalog)
        assertEquals(setOf(sos, bassin), hors.map { it.content }.toSet())

        val dans = RecommendationEngine.recommend(entry(pain = 6, zones = listOf(PainZone.BASSIN)), catalog)
        assertEquals(listOf(sos), dans.map { it.content })
    }

    @Test
    fun `sans etat general la douleur vaut 0 et le mode SOS n'est pas actif`() {
        val sos = content(ContentType.AUDIO, "sos")
        val bassin = content(ContentType.VIDEO, "bassin")
        val catalog = mapOf(
            sos to setOf(JournalTag.Sos, JournalTag.Zone(PainZone.BASSIN)),
            bassin to setOf<JournalTag>(JournalTag.Zone(PainZone.BASSIN))
        )

        val result = RecommendationEngine.recommend(entry(pain = null, zones = listOf(PainZone.BASSIN)), catalog)

        assertEquals(setOf(sos, bassin), result.map { it.content }.toSet())
    }

    @Test
    fun `a score egal l'ordre est audio, video, pdf puis fiche outil`() {
        val toolbox = content(ContentType.TOOLBOX, "t")
        val pdf = content(ContentType.PDF, "p")
        val video = content(ContentType.VIDEO, "v")
        val audio = content(ContentType.AUDIO, "a")
        // Insertion volontairement dans l'ordre inverse de la priorité.
        val catalog = linkedMapOf<ContentRef, Set<JournalTag>>(
            toolbox to setOf(JournalTag.Zone(PainZone.BASSIN)),
            pdf to setOf(JournalTag.Zone(PainZone.BASSIN)),
            video to setOf(JournalTag.Zone(PainZone.BASSIN)),
            audio to setOf(JournalTag.Zone(PainZone.BASSIN))
        )

        val result = RecommendationEngine.recommend(entry(zones = listOf(PainZone.BASSIN)), catalog)

        assertEquals(listOf(audio, video, pdf, toolbox), result.map { it.content })
    }

    @Test
    fun `a score et type egaux l'ordre du catalogue est conserve`() {
        val premier = content(ContentType.VIDEO, "premier")
        val second = content(ContentType.VIDEO, "second")
        val catalog = linkedMapOf<ContentRef, Set<JournalTag>>(
            second to setOf(JournalTag.Zone(PainZone.BASSIN)),
            premier to setOf(JournalTag.Zone(PainZone.BASSIN))
        )

        val result = RecommendationEngine.recommend(entry(zones = listOf(PainZone.BASSIN)), catalog)

        assertEquals(listOf(second, premier), result.map { it.content })
    }

    @Test
    fun `une saisie sans aucun tag garde tout le catalogue a score nul`() {
        val pdf = content(ContentType.PDF, "neutre.pdf")
        val audio = content(ContentType.AUDIO, "neutre_audio")
        val catalog = linkedMapOf<ContentRef, Set<JournalTag>>(
            pdf to emptySet(),
            audio to emptySet()
        )

        // Qualité du jour absente + aucune zone/nausée/activité : l'ensemble de tags est vide.
        val result = RecommendationEngine.recommend(entry(quality = null), catalog)

        assertEquals(listOf(audio, pdf), result.map { it.content })
        assertTrue(result.all { it.matchingTagCount == 0 })
    }
}
