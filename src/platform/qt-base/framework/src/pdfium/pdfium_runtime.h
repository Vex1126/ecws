#ifndef PDFIUMRUNTIME_H
#define PDFIUMRUNTIME_H

/// Call once after QGuiApplication exists, before loading QML that uses PDFium
void PdfiumInitRuntime();

/// Call on application shutdown (pairs PdfiumInitRuntime)
void PdfiumShutdownRuntime();

#endif
