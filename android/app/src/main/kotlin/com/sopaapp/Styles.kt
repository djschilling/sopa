package com.sopaapp

import androidx.compose.ui.graphics.Color

class Style(val threshold: Int, val de: String, val en: String, vararg colors: Long) {
    val name
        get() = t(de, en)

    val dark = threshold == 75 || threshold == 300
    val cream = Color(colors[0])
    val paper = Color(colors[1])
    val ink = Color(colors[2])
    val secondary = Color(colors[3])
    val sand = Color(colors[4])
    val tint = Color(colors[5])
    val orange = Color(colors[6])
    val purple = Color(colors[7])
    val mint = Color(colors[8])
    val gold = Color(colors[9])
    val green = Color(colors[10])
    val violet = Color(colors[11])
    val rim = Color(colors[12])
    val tray = Color(colors[13])
    val tile = Color(colors[14])
    val empty = Color(colors[15])
    val pipe = Color(colors[16])
    val water = Color(colors[17])
}

val styles =
    listOf(
        Style(
            0,
            "Baukasten",
            "Baukasten",
            0xfffff0d6,
            0xfffffbef,
            0xff3b2540,
            0xff745660,
            0xffe6c6a9,
            0xff007968,
            0xffff7849,
            0xffd7c6ff,
            0xff56d8bd,
            0xffffb419,
            0xff007968,
            0xff7540c9,
            0xffecc6a3,
            0xffb1866b,
            0xfffff9e9,
            0xfff3dbbf,
            0xffff7849,
            0xff007968,
        ),
        Style(
            30,
            "Pastell",
            "Pastel",
            0xffffeff5,
            0xfffffaff,
            0xff452d54,
            0xff75526b,
            0xffe2c3da,
            0xff2a7084,
            0xffffa4bd,
            0xffd2c7ff,
            0xff98e7dd,
            0xffffb43d,
            0xff15758a,
            0xff9146b7,
            0xffeccfe9,
            0xffbe93bd,
            0xfffffbff,
            0xfff3e2ef,
            0xfff56595,
            0xff188a9d,
        ),
        Style(
            75,
            "Nacht",
            "Night blocks",
            0xff13182c,
            0xff29304d,
            0xfff7f5ff,
            0xffc3c6e1,
            0xff515c82,
            0xff56e5d7,
            0xffb44142,
            0xff574496,
            0xff116c6d,
            0xffffca53,
            0xff4fe7d2,
            0xffc0a4ff,
            0xff424e7a,
            0xff12162b,
            0xff353f66,
            0xff252d4a,
            0xffff936a,
            0xff2ae0ce,
        ),
        Style(
            150,
            "Holz",
            "Wooden toys",
            0xfff9e4c3,
            0xffffefd7,
            0xff412519,
            0xff79523a,
            0xffc9986b,
            0xff266145,
            0xfff79a50,
            0xffeebc84,
            0xffbacf9d,
            0xffffb016,
            0xff24674e,
            0xff89314c,
            0xffaf7144,
            0xff66371c,
            0xfff2c28f,
            0xffd59c66,
            0xffb84326,
            0xff126455,
        ),
        Style(
            225,
            "Linienplan",
            "Transit map",
            0xffeff4f7,
            0xffffffff,
            0xff102944,
            0xff47627a,
            0xffbbcfd9,
            0xff005cab,
            0xffff8653,
            0xffadcbff,
            0xff64dec6,
            0xffffba21,
            0xff0065ba,
            0xffae1c57,
            0xffc3d3de,
            0xffb8cdda,
            0xffffffff,
            0xffebf2f6,
            0xffe84923,
            0xff0065ba,
        ),
        Style(
            300,
            "Gold",
            "Golden edition",
            0xff211c1a,
            0xff39302c,
            0xfffff1cc,
            0xffe1caaa,
            0xff796244,
            0xffffda75,
            0xff885018,
            0xff66442b,
            0xff495e48,
            0xffffcf59,
            0xff61edbf,
            0xffffbc58,
            0xffd9ac59,
            0xff392919,
            0xff59402a,
            0xff332921,
            0xffffc34d,
            0xff4ce0ad,
        ),
    )

fun achievementNames() =
    listOf(
        t("10 perfekte Level in Folge", "10 perfect levels in a row"),
        t("Ein Kapitel abschließen", "Finish a chapter"),
        t("100 Sterne sammeln", "Collect 100 stars"),
        t("7 Tagesrätsel in Folge", "Solve 7 dailies in a row"),
        t("Alle 300 Sterne sammeln", "Collect all 300 stars"),
    )

fun chapterName(index: Int) =
    listOf(
        t("Erste Schritte", "First steps"),
        t("Um die Ecke", "Around the bend"),
        t("Über den Rand", "Wrap around"),
        t("Verbindungen", "Connections"),
        t("Vorausdenken", "Think ahead"),
        t("Meisterwerke", "Masterworks"),
    )[index]
