package com.bionz.looklab.mods

/** One catalog mod as assets/mods/phone_mods.json pins it for one camera target and build. */
class PhoneMod(
    val id: String,
    val filename: String,
    val title: String,
    val exclusiveGroup: String?,
    val requiresAck: Boolean,
    val warning: String?,
    /** A file is published for this target and build; [artifact] pins it. */
    val available: Boolean,
    /** Its path under the APK's assets/mods/, size and SHA-256. */
    val artifact: Artifact?,
    /** Why there is none, when not [available]. */
    val reason: String?,
)

/**
 * The phone's catalog of installable mods for one camera target and build:
 * the view of assets/mods/phone_mods.json ([PhoneModLibrary]) the Mac's
 * plan gets. The files themselves are in the APK's assets under [assetDir]
 * when the build ran tool/fetch_mods.py; they are checked against the pins
 * before any USB command.
 */
class PhoneModCatalog(
    /** The Mod Manager's own target id for this body ("ilce_6400"). */
    val catalogTargetId: String,
    val model: String,
    val firmware: String,
    /**
     * The internal build the files are for ("8.2.5.7"); empty when the target
     * has one; null when the target has several and the camera's was not read
     * (every file made for one build is then refused).
     */
    val build: String?,
    /** How the phone tells this target's builds apart; null when it has one. */
    val probe: CameraBuild.Probe?,
    /** The Mod Loader v2 release for this target, or null when none is published. */
    val loaderRelease: String?,
    /** Why there is no Mod Loader v2 for this target. */
    val loaderReason: String?,
    val assetDir: String,
    val mods: List<PhoneMod>,
) {
    fun byId(id: String): PhoneMod? = mods.firstOrNull { it.id == id }

    /** "ILCE-6400 firmware 2.00, build 8.2.5.7", "ILCE-6400A firmware 1.01", or "... (build not read)". */
    val cameraWords: String get() = "$model firmware $firmware" + when {
        build == null -> " (build not read)"
        build.isEmpty() -> ""
        else -> ", build $build"
    }

    /** For each available mod whose file this build lacks or that differs from its pin: the problem. */
    fun fileProblems(source: ArtifactSource): Map<String, String> = mods
        .filter { it.available && it.artifact != null }
        .mapNotNull { mod -> VerifiedArtifacts.problems(source, listOf(mod.artifact!!)).firstOrNull()?.let { mod.id to it } }
        .toMap()

    /**
     * plan_install()'s catalog in build_catalog()'s shape: the pinned mods,
     * then the custom ones. A mod is available only when it is published for
     * this target and build and its file is in the APK and matches
     * ([missing] gives the others' reasons), as the Mac counts a mod available
     * only when its file is found and parses.
     */
    fun plannerCatalog(custom: List<CustomMod>, missing: Map<String, String> = emptyMap()): Map<String, Any?> {
        val runtime = mutableListOf<Map<String, Any?>>()
        for (m in mods) {
            val available = m.available && m.id !in missing
            runtime += linkedMapOf(
                "id" to m.id,
                "title" to m.title,
                "filename" to m.filename,
                "exclusive_group" to m.exclusiveGroup,
                "requires_ack" to m.requiresAck,
                "warning" to m.warning,
                "available" to available,
                "unavailable_reason" to if (available) null else (missing[m.id] ?: m.reason),
                "path" to if (available) "$assetDir/${m.artifact!!.name}" else null,
                "smod" to if (available) mapOf("sha256" to m.artifact!!.sha256) else null,
            )
        }
        for (c in custom) {
            val e = c.toMap()
            runtime += linkedMapOf(
                "id" to e["id"],
                "title" to e["title"],
                "filename" to e["filename"],
                "exclusive_group" to e["exclusive_group"],
                // Unlike the Mac (no warning on custom mods): always the risky-mod acknowledgement.
                "requires_ack" to true,
                "warning" to customWarning(),
                "available" to e["available"],
                "unavailable_reason" to e["unavailable_reason"],
                "path" to e["path"],
                "smod" to mapOf("sha256" to c.info.sha256),
            )
        }
        return linkedMapOf(
            "target_id" to catalogTargetId,
            "max_active_runtime_mods" to MAX_ACTIVE_RUNTIME_MODS,
            "runtime_mods" to runtime,
            "pmca_tweaks" to emptyList<Any?>(),
        )
    }

    /**
     * The phone's warning on every custom .mod (controller ruling; the Mac
     * has none): it makes plan_install() ask for the explicit confirmation.
     */
    fun customWarning(): String = "Not from the release: verify this file was built for $cameraWords, before switching it on."

    companion object {
        /** catalog.MAX_ACTIVE_RUNTIME_MODS. */
        const val MAX_ACTIVE_RUNTIME_MODS = 12L

        /** Why a file made for one build is not sent (tool/fetch_mods.py UNKNOWN_BUILD_REASON). */
        const val UNKNOWN_BUILD =
            "The camera's build was not read, or its fingerprint is not one of the builds the phone " +
                "has files for: no file made for one build is sent (the phone never guesses)."
    }
}

/**
 * One of the Mod Manager's targets with runtime mods (catalog.py
 * SUPPORTED_CATALOG_TARGETS), as phone_mods.json serves it: the body and
 * firmware, the internal builds the phone has files for (the first is the
 * default; the Mac does not tell them apart), the Mod Loader v2 release, and
 * each mod's file per build.
 */
class PhoneModTarget(
    val targetId: String,
    val model: String,
    val firmware: String,
    val builds: List<String>,
    /** How the phone reads which build the camera has; null when the target has one build. */
    val probe: CameraBuild.Probe?,
    val loaderRelease: String?,
    val loaderReason: String?,
    val assetDir: String,
    private val entries: List<Entry>,
) {
    /** [warning]: the file's own warning, replacing the catalog's for this build (phone_mods.json). */
    class File(val build: String, val artifact: Artifact?, val reason: String?, val warning: String? = null)

    class Entry(
        val id: String,
        val filename: String,
        val title: String,
        val exclusiveGroup: String?,
        val requiresAck: Boolean,
        val warning: String?,
        val computerOnlyReason: String?,
        val files: List<File>,
    )

    /**
     * The build whose files the phone may send: on a target without a probe,
     * its one build; else [build] when the table names it, null otherwise
     * (controller ruling: never guessed).
     */
    fun resolve(build: String?): String? = when {
        probe == null -> builds.first()
        build != null && build in builds -> build
        else -> null
    }

    /** The catalog for the camera's [build] (see [resolve]). */
    fun catalog(build: String? = null): PhoneModCatalog {
        val b = resolve(build)
        return PhoneModCatalog(
            catalogTargetId = targetId,
            model = model,
            firmware = firmware,
            build = b,
            probe = probe,
            loaderRelease = loaderRelease,
            loaderReason = loaderReason,
            assetDir = assetDir,
            mods = entries.map { e ->
                val file = if (b == null) null else e.files.firstOrNull { it.build == b }
                val artifact = if (e.computerOnlyReason == null) file?.artifact else null
                PhoneMod(
                    id = e.id,
                    filename = e.filename,
                    title = e.title,
                    exclusiveGroup = e.exclusiveGroup,
                    requiresAck = e.requiresAck,
                    warning = (if (artifact != null) file?.warning else null) ?: e.warning,
                    available = artifact != null,
                    artifact = artifact,
                    reason = e.computerOnlyReason
                        ?: (if (b == null) PhoneModCatalog.UNKNOWN_BUILD else file?.reason)
                        ?: "No file for ${e.filename} in the phone's catalog.",
                )
            },
        )
    }

    /** Every pinned file of every build, for the APK check. */
    fun allArtifacts(): List<Artifact> = entries.flatMap { e -> e.files.mapNotNull { it.artifact } }
}

/**
 * assets/mods/phone_mods.json: the Mod Manager's targets the phone serves,
 * written by tool/fetch_mods.py from catalog.py and its pins.
 */
class PhoneModLibrary(val targets: List<PhoneModTarget>) {

    fun target(targetId: String): PhoneModTarget? = targets.firstOrNull { it.targetId == targetId }

    /**
     * The target for a camera's identity, as the Mac's plan accepts a camera
     * only for its own target: the model, and the firmware when it was read.
     * Null when the Mod Manager has no runtime mods for this camera.
     */
    fun forCamera(model: String, firmware: String): PhoneModTarget? {
        val m = model.trim()
        val fw = firmware.trim()
        if (m.isEmpty()) return null
        return targets.firstOrNull { it.model.equals(m, ignoreCase = true) && (fw.isEmpty() || it.firmware == fw) }
    }

    /** "ILCE-6400 firmware 2.00, ILCE-6400A firmware 1.01". */
    fun supportedWords(): String = targets.joinToString(", ") { "${it.model} firmware ${it.firmware}" }

    companion object {
        /** The Flutter asset key (the APK path is flutter_assets/ + this). */
        const val ASSET = "assets/mods/phone_mods.json"

        @Suppress("UNCHECKED_CAST")
        fun parse(text: String): PhoneModLibrary {
            val root = PyJson.loads(text).asMap()
            fun s(m: Map<String, Any?>, k: String) = m[k] as? String
            val assetDir = s(root, "asset_dir") ?: "mods"
            val targets = (root["targets"] as? List<Map<String, Any?>> ?: emptyList()).map { t ->
                val entries = (t["mods"] as? List<Map<String, Any?>> ?: emptyList()).map { m ->
                    val filename = Smod.validateModFilename(s(m, "filename") ?: error("mod without filename"))
                    val files = (m["files"] as? List<Map<String, Any?>> ?: emptyList()).map { f ->
                        val available = f["available"] == true
                        PhoneModTarget.File(
                            build = s(f, "build").orEmpty(),
                            artifact = if (available) {
                                val asset = s(f, "asset") ?: error("$filename without asset")
                                require(asset.split('/').let { p -> p.size == 2 && p.none { it.isEmpty() || it == ".." } && p[1] == filename }) {
                                    "$filename: unexpected asset path $asset"
                                }
                                Artifact(asset, (f["size"] as Number).toInt(), s(f, "sha256") ?: error("$filename without sha256"))
                            } else {
                                null
                            },
                            reason = s(f, "reason"),
                            warning = s(f, "warning"),
                        )
                    }
                    PhoneModTarget.Entry(
                        id = s(m, "id") ?: error("mod without id"),
                        filename = filename,
                        title = s(m, "title") ?: filename,
                        exclusiveGroup = s(m, "exclusive_group"),
                        requiresAck = m["requires_ack"] == true,
                        warning = s(m, "warning"),
                        computerOnlyReason = if (m["computer_only"] == true) (s(m, "reason") ?: "Computer only.") else null,
                        files = files,
                    )
                }
                val builds = (t["builds"] as? List<*>)?.map { it.toString() }?.takeIf { it.isNotEmpty() } ?: listOf("")
                val probe = (t["build_probe"] as? Map<String, Any?>)?.let { CameraBuild.Probe.parse(it) }
                require(probe == null || probe.builds.values.toSet() == builds.toSet()) {
                    "build_probe must name every build of ${s(t, "target_id")}"
                }
                PhoneModTarget(
                    targetId = s(t, "target_id") ?: error("target without id"),
                    model = s(t, "model").orEmpty(),
                    firmware = s(t, "firmware_version").orEmpty(),
                    builds = builds,
                    probe = probe,
                    loaderRelease = s(t, "loader_release"),
                    loaderReason = s(t, "loader_reason"),
                    assetDir = assetDir,
                    entries = entries,
                )
            }
            require(targets.isNotEmpty()) { "phone_mods.json has no target" }
            return PhoneModLibrary(targets)
        }
    }
}
