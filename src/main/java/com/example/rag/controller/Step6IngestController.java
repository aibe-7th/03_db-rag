package com.example.rag.controller;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import com.example.rag.service.IngestService;

import lombok.RequiredArgsConstructor;

@Controller
@RequiredArgsConstructor
public class Step6IngestController {

    private final IngestService ingestService;

    @GetMapping("/step6")
    public String form() {
        return "step6";
    }

    @PostMapping("/step6")
    public String ingest(@RequestParam(defaultValue = "400") int chunkSize,
                          RedirectAttributes ra) {
        int count = ingestService.ingest(chunkSize);
        ra.addFlashAttribute("message",
                "chunkSize=" + chunkSize + " 로 적재 완료: 조각 " + count + "개");
        return "redirect:/step6";
    }

    @PostMapping("/step6/clear")
    public String clear(RedirectAttributes ra) {
        ingestService.clear();
        ra.addFlashAttribute("message", "sample.txt 조각을 모두 삭제했다");
        return "redirect:/step6";
    }
}
