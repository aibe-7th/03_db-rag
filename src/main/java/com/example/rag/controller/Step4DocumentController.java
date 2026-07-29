package com.example.rag.controller;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import com.example.rag.service.DocumentService;

import lombok.RequiredArgsConstructor;

@Controller
@RequiredArgsConstructor
public class Step4DocumentController {

    private final DocumentService documentService;

    @GetMapping("/step4")
    public String form() {
        return "step4";
    }

    @PostMapping("/step4")
    public String save(@RequestParam String content,
                        @RequestParam(defaultValue = "general") String category,
                        RedirectAttributes ra) {
        documentService.save(content, category);
        ra.addFlashAttribute("message", "저장 완료: " + content);
        return "redirect:/step4";
    }
}
