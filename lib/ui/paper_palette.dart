import 'package:flutter/material.dart';

const ink = Color(0xff302c27);
const brandInk = Color(0xff70472f);
const muted = Color(0xff776a5b);
const green = Color(0xff4e5a42);
const burgundy = Color(0xff7a4a4a);
const line = Color(0xffe4dacb);
const paper = Color(0xfff7f2e8);
const originalPanelColor = paper;
const appPaper = Color(0xffeee9e0);
const serif = 'NanumMyeongjo';
const developmentSerif = 'WritingHumanDevelopment';
const developmentFontLabel = '쓰는 인간체';
const appFontFamily = developmentSerif;
const hanjaFallback = 'WritingHumanHanja';
const readingFallback = 'WritingHumanReadingFallback';
const bundledReadingFallback = [
  hanjaFallback,
  readingFallback,
  'WritingHumanClassicHanja',
  'WritingHumanRareHanja',
  'WritingHumanGreek',
];
const appFontFallback = [serif, 'NanumGothic', ...bundledReadingFallback];
const japaneseReadingFallback = [
  serif,
  'NanumGothic',
  readingFallback,
  hanjaFallback,
];
const paperColors = [
  paper,
  Color(0xfff3e7d2),
  Color(0xffe9e6df),
  Color(0xfff3dfbd),
];
const paperNames = ['순면지', '미색지', '회백지', '크림지'];
const paperGrainOpacity = [.24, .16, .11, .30];
const penColors = [ink, brandInk, Color(0xff5b6f8e)];
const fontNames = ['나눔명조', '나눔명조 Bold', '나눔고딕'];

/// A quieter sheet for controls, tinted by the current writing paper.
Color panelPaperColor(Color stock) =>
    Color.lerp(stock, const Color(0xfff5efe3), .72)!;
Color panelMenuColor(Color stock) => Color.lerp(stock, brandInk, .06)!;
Color panelSelectedColor(Color panel) => Color.lerp(panel, brandInk, .12)!;

const panelSwitchTrack = Color(0xff74503c);
const panelSwitchThumb = Color(0xfffffaf1);
const panelGrainOpacity = .14;
