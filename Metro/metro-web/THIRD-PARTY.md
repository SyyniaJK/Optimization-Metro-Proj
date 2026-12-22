# References and reading data

The station sign is an independently implemented HTML/CSS interpretation of JR East's horizontal station sign: white ground, prominent station name, romanization, line-color directional band, station-number box, and adjacent stations. Kana is omitted to follow this project's kanji-first presentation. The station numbers are positions within this map's route data, not official railway station numbers. No JR logo, font file, photograph, or generator source code is bundled.

- JR East, station-numbering introduction and station-sign examples: https://www.jreast.co.jp/press/2016/tokyo/20160804_t01.pdf
- Design research: ButTaiwan/eki station-sign generator: https://github.com/ButTaiwan/eki

## KANJIDIC2

This project uses on-reading candidates from the KANJIDIC2 dictionary file, copyright James William BREEN and the Electronic Dictionary Research and Development Group (EDRDG).

- Project and documentation: https://www.edrdg.org/wiki/index.php/KANJIDIC_Project
- Reading-field documentation (`ja_on`): https://www.edrdg.org/kanjidic/kanjidic2_ov_legacy.html
- Data source: https://www.edrdg.org/kanjidic/kanjidic2.xml.gz
- EDRDG licence statement: https://www.edrdg.org/edrdg/licence.html
- Creative Commons Attribution-ShareAlike 4.0: https://creativecommons.org/licenses/by-sa/4.0/
- Full licence: https://creativecommons.org/licenses/by-sa/4.0/legalcode

Changes: extracted only the map's required on-reading characters to `scripts/onyomi.json`; selected readings and added compound rules in `scripts/readings.py`; converted them into Hepburn-style romanization in station `romaji` fields. This dictionary subset and the derived reading data are distributed under CC BY-SA 4.0. Other application code is separate. The source data was obtained on 2026-10-02.

Readings deliberately follow Japanese on-yomi, including names normally read using Chinese pronunciation. They are project-specific readings, not a claim about official Japanese railway names. For example, 上海 is Jōkai, 南京 is Nankyō, and 松江 is Shōkō. Multiple on-readings are resolved by the explicit overrides and dictionary candidates; no English place-name translation or kun-yomi conversion is used.

To update the dictionary, download the above gzip file to `.work/kanjidic2.xml.gz`, run `python scripts/prepare-readings.py`, then `python scripts/build.py`. Regular app use is entirely offline and does not fetch dictionary data.
