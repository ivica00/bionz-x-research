package com.bionz.looklab.mods

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** assets/mods/phone_mods.json, its pins per target and build, and the catalogs the planner gets from it. */
class PhoneModCatalogTest {
    @get:Rule
    val tmp = TemporaryFolder()

    private val library = PhoneModLibrary.parse(ModVectors.phoneManifest())
    private val a6400 = library.target("ilce_6400")!!
    private val catalog = a6400.catalog("8.2.5.7")

    @Test
    fun everyTargetOfTheModManagerIsServed() {
        assertEquals(listOf("ilce_6400", "ilce_6400a"), library.targets.map { it.targetId })
        assertEquals(listOf("8.2.5.7", "8.2.6.0"), a6400.builds)
        assertEquals(ReleaseBuild5.TAG, a6400.loaderRelease)
        // The WiFiSync mod's own pins (LIBFSYS_FNV4096), generated into phone_mods.json.
        assertEquals(mapOf(0x61E41F02L to "8.2.5.7", 0xE1C5B626L to "8.2.6.0"), a6400.probe!!.builds)
        val a = library.target("ilce_6400a")!!
        assertEquals("ILCE-6400A" to "1.01", a.model to a.firmware)
        assertEquals(listOf(""), a.builds)
        assertNull(a.probe)
        // Controller ruling: no Mod Loader v2 is published for the ILCE-6400A and its firmware is not read.
        assertNull(a.loaderRelease)
        assertTrue(a.loaderReason!!.startsWith("Install from the computer for now"))
    }

    @Test
    fun theCameraPicksItsTargetAsTheMacsPlanAcceptsIt() {
        assertEquals("ilce_6400", library.forCamera("ILCE-6400", "2.00")!!.targetId)
        assertEquals("ilce_6400a", library.forCamera("ILCE-6400A", "1.01")!!.targetId)
        // The Mac reads no firmware on the 6400A: the model picks the target, the identity check refuses later.
        assertEquals("ilce_6400a", library.forCamera("ILCE-6400A", "")!!.targetId)
        assertNull(library.forCamera("ILCE-6400", "1.00"))
        assertNull(library.forCamera("ZV-E10", "2.00"))
        assertNull(library.forCamera("", "2.00"))
    }

    @Test
    fun build8257PinsTheFilesPublishedForIt() {
        assertEquals("ilce_6400", catalog.catalogTargetId)
        assertEquals("ILCE-6400" to "8.2.5.7", catalog.model to catalog.build)
        assertEquals(
            listOf(
                "menu_touch_full", "arrivederci", "rear_lcd_60fps", "mods_tab_look", "open_gate_sensor", "open_gate_32",
                "wifisync", "film_simulations", "film_post",
            ),
            catalog.mods.map { it.id },
        )
        assertEquals(
            setOf("menu_touch_full", "arrivederci", "rear_lcd_60fps", "open_gate_sensor", "open_gate_32", "wifisync"),
            catalog.mods.filter { it.available }.map { it.id }.toSet(),
        )
        // Arrivederci on 8.2.5.7: the tone curve only, no colour matrix (nothing saved in Backup.bin).
        assertEquals(
            Artifact("ilce_6400-8.2.5.7/Arrivederci.mod", 1692, "a34256b880d2d798d33e3c2765c665149490764e85bb62ee996091a9d2b0ca13"),
            catalog.byId("arrivederci")!!.artifact,
        )
        // Its own warning replaces the catalog's colour-matrix one for this build.
        assertTrue(catalog.byId("arrivederci")!!.warning!!.startsWith("Tone curve only on 8.2.5.7"))
        assertTrue(catalog.byId("arrivederci")!!.requiresAck)
        // RearLcd60fps: the 8.2.6.0 file, its hook and calls checked on 8.2.5.7 (same offsets and code).
        assertEquals(
            Artifact("ilce_6400-8.2.5.7/RearLcd60fps.mod", 768, "7767a887ffed98217d99fe7a6b7701a7e33bca2c299e7b2109c312700d3eb2af"),
            catalog.byId("rear_lcd_60fps")!!.artifact,
        )
        // The touch mod is the loader release's own file.
        val touch = catalog.byId("menu_touch_full")!!.artifact!!
        assertEquals("ilce_6400-8.2.5.7/MenuTouchFull.mod", touch.name)
        assertEquals(ReleaseBuild5.TOUCH_MOD.size to ReleaseBuild5.TOUCH_MOD.sha256, touch.size to touch.sha256)
        for (m in catalog.mods.filter { !it.available }) {
            assertNull(m.artifact)
            assertTrue(m.id, m.id in setOf("mods_tab_look", "film_simulations", "film_post"))
        }
        // FilmSimulations and FilmPost keep their hooks in a per-build table the release core cannot read.
        for (id in listOf("film_simulations", "film_post")) {
            assertTrue(id, catalog.byId(id)!!.reason!!.contains("per-build table (SMOD v2 flag 64, \"TGT1\")"))
        }
        // ModsTabLook's 8.2.5.7 port waits for a Mod Loader release that looks for its hook there.
        assertTrue(catalog.byId("mods_tab_look")!!.reason!!.contains("looks for its hook at the 8.2.6.0 address only"))
        assertEquals("ILCE-6400 firmware 2.00, build 8.2.5.7", catalog.cameraWords)
    }

    @Test
    fun build8260GetsTheFilesTheModManagerBundles() {
        val c = a6400.catalog("8.2.6.0")
        assertEquals("8.2.6.0", c.build)
        assertEquals(
            setOf("menu_touch_full", "rear_lcd_60fps", "mods_tab_look", "open_gate_sensor", "open_gate_32", "wifisync"),
            c.mods.filter { it.available }.map { it.id }.toSet(),
        )
        assertEquals(
            Artifact("ilce_6400-8.2.6.0/RearLcd60fps.mod", 768, "7767a887ffed98217d99fe7a6b7701a7e33bca2c299e7b2109c312700d3eb2af"),
            c.byId("rear_lcd_60fps")!!.artifact,
        )
        // The 8.2.6.0 Arrivederci keeps its colour matrix (saved in Backup.bin): computer only.
        assertFalse(c.byId("arrivederci")!!.available)
        assertTrue(c.byId("arrivederci")!!.reason!!.startsWith("Computer only for now"))
        assertTrue(c.byId("arrivederci")!!.warning!!.contains("Backup.bin"))
        assertEquals(
            Artifact("ilce_6400-8.2.6.0/ModsTabLook.mod", 2000, "07a684c6c29e08b4001708b92cc10c4847a05ec8247f60859de5e8b110e05f15"),
            c.byId("mods_tab_look")!!.artifact,
        )
    }

    @Test
    fun wifiSyncIsOneFileForEveryTargetAndBuild() {
        val sha = "7802fe52c354b8e84a989a9075ca1dd6eae2ae0f7c88ba5de232fea5e0410258"
        assertEquals(
            listOf(
                Artifact("ilce_6400-8.2.5.7/WiFiSync.mod", 122448, sha),
                Artifact("ilce_6400-8.2.6.0/WiFiSync.mod", 122448, sha),
                Artifact("ilce_6400a/WiFiSync.mod", 122448, sha),
            ),
            listOf(catalog, a6400.catalog("8.2.6.0"), library.target("ilce_6400a")!!.catalog())
                .map { it.byId("wifisync")!!.artifact },
        )
    }

    @Test
    fun anUnknownBuildGetsNoFileMadeForOneBuild() {
        for (unknown in listOf(null, "9.9.9.9")) {
            val c = a6400.catalog(unknown)
            assertNull(c.build)
            assertTrue(c.mods.none { it.available })
            for (m in c.mods) assertEquals(PhoneModCatalog.UNKNOWN_BUILD, m.reason)
            assertEquals("ILCE-6400 firmware 2.00 (build not read)", c.cameraWords)
        }
        // The 6400A has one build: its files follow the Mac, whatever is passed.
        assertEquals("", library.target("ilce_6400a")!!.catalog(null).build)
    }

    @Test
    fun the6400aCatalogKeepsArrivederciOnTheComputer() {
        val c = library.target("ilce_6400a")!!.catalog()
        assertEquals(c.mods.map { it.id }.toSet() - "arrivederci", c.mods.filter { it.available }.map { it.id }.toSet())
        assertTrue(c.byId("arrivederci")!!.reason!!.startsWith("Computer only for now"))
        assertEquals("ilce_6400a/MenuTouchFull.mod", c.byId("menu_touch_full")!!.artifact!!.name)
        assertEquals("ILCE-6400A firmware 1.01", c.cameraWords)
    }

    @Test
    fun everyPinnedPathStaysInItsFolder() {
        for (t in library.targets) {
            for (a in t.allArtifacts()) {
                val parts = a.name.split('/')
                assertEquals(a.name, 2, parts.size)
                assertTrue(a.name, parts[0] == t.targetId || parts[0].startsWith("${t.targetId}-"))
            }
        }
    }

    @Test
    fun aFileThatDiffersFromItsPinIsRefused() {
        val good = ByteArray(300) { (it * 3).toByte() }
        val sha = VerifiedArtifacts.sha256(good)
        fun file(name: String) = """{"build":"","available":true,"asset":"t/$name","size":300,"sha256":"$sha"}"""
        val text = """{"targets":[{"target_id":"t","model":"M","firmware_version":"1","builds":[""],"mods":[
            {"id":"a","filename":"A.mod","title":"A","files":[${file("A.mod")}]},
            {"id":"b","filename":"B.mod","title":"B","files":[${file("B.mod")}]},
            {"id":"c","filename":"C.mod","title":"C","files":[${file("C.mod")}]},
            {"id":"d","filename":"D.mod","title":"D","files":[{"build":"","available":false,"reason":"none yet"}]}]}]}"""
        val small = PhoneModLibrary.parse(text).targets.single().catalog()
        val changed = good.copyOf().also { it[7] = (it[7] + 1).toByte() }
        val files = mapOf("t/A.mod" to good, "t/B.mod" to changed, "t/C.mod" to good.copyOf(299))
        val problems = small.fileProblems { files[it] }
        assertEquals(setOf("b", "c"), problems.keys)
        assertTrue(problems["b"]!!.contains("SHA-256 differs"))
        assertTrue(problems["c"]!!.contains("299 bytes, expected 300"))
        assertEquals("t/A.mod: not in this build", small.fileProblems { null }["a"])
        @Suppress("UNCHECKED_CAST")
        val planned = small.plannerCatalog(emptyList(), problems)["runtime_mods"] as List<Map<String, Any?>>
        assertEquals(listOf(true, false, false, false), planned.map { it["available"] })
        assertEquals(problems["b"], planned[1]["unavailable_reason"])
        assertEquals("none yet", planned[3]["unavailable_reason"])
    }

    @Test
    fun anAssetPathOutsideItsFolderIsRefused() {
        val text = """{"targets":[{"target_id":"t","builds":[""],"mods":[{"id":"a","filename":"A.mod","title":"A",
            "files":[{"build":"","available":true,"asset":"../A.mod","size":1,"sha256":"00"}]}]}]}"""
        assertTrue(runCatching { PhoneModLibrary.parse(text) }.isFailure)
    }

    @Test
    fun thePlannerCatalogsAreTheOnesTheMacVectorsUse() {
        @Suppress("UNCHECKED_CAST")
        val vectors = ModVectors.load("plan_vectors.json")["catalogs"] as Map<String, Any?>
        assertEquals(vectors["phone"], catalog.plannerCatalog(emptyList()))
        assertEquals(vectors["phone_8260"], a6400.catalog("8.2.6.0").plannerCatalog(emptyList()))
        assertEquals(vectors["phone_unknown_build"], a6400.catalog(null).plannerCatalog(emptyList()))
        assertEquals(vectors["phone_6400a"], library.target("ilce_6400a")!!.catalog().plannerCatalog(emptyList()))
        val store = CustomModStore(tmp.newFolder())
        store.import("WiFiSyncTest.mod", ModVectors.bytes(ModVectors.case("smod_vectors.json", "good_v2")))
        store.import("LegacyV1.mod", ModVectors.bytes(ModVectors.case("smod_vectors.json", "good_v1")))
        // The Mac's custom entries, with the phone's one intentional difference: a warning and the acknowledgement.
        val mac = vectors["phone_with_custom"].asMap()
        val expected = LinkedHashMap(mac).apply {
            this["runtime_mods"] = mac["runtime_mods"].asList().map { m ->
                val entry = LinkedHashMap(m.asMap())
                if (entry["id"].toString().startsWith(CustomModStore.ID_PREFIX)) {
                    entry["requires_ack"] = true
                    entry["warning"] = catalog.customWarning()
                }
                entry
            }
        }
        assertEquals(
            ParityFixtures.canon(expected),
            ParityFixtures.canon(catalog.plannerCatalog(store.list().sortedBy { it.filename != "WiFiSyncTest.mod" })),
        )
        assertNotNull(catalog.byId("open_gate_32")!!.exclusiveGroup)
        assertEquals(
            "Not from the release: verify this file was built for ILCE-6400 firmware 2.00, build 8.2.5.7, before switching it on.",
            catalog.customWarning(),
        )
    }
}
