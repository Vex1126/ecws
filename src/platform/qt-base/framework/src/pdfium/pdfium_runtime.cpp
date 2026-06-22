#include "pdfium_runtime.h"

#include "fpdfview.h"

void PdfiumInitRuntime()
{
    FPDF_InitLibrary();
}

void PdfiumShutdownRuntime()
{
    FPDF_DestroyLibrary();
}
