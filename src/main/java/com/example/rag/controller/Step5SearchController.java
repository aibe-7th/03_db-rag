package com.example.rag.controller;

import java.util.List;

import org.springframework.ai.document.Document;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import com.example.rag.service.SearchService;

import lombok.RequiredArgsConstructor;

@Controller
@RequiredArgsConstructor
public class Step5SearchController {

    private final SearchService searchService;

    @GetMapping("/step5")
    public String form() {
        return "step5";
    }

    @PostMapping("/step5")
    public String search(@RequestParam String query,
                          @RequestParam(defaultValue = "4") int topK,
                          @RequestParam(defaultValue = "0.5") double threshold,
                          Model model) {
        List<Document> results = searchService.search(query, topK, threshold);
        model.addAttribute("results", results);
        model.addAttribute("query", query);
        model.addAttribute("topK", topK);
        model.addAttribute("threshold", threshold);
        // 검색을 실행했는지 여부 - "아직 검색 안 함"과 "결과 0건"을 구분하기 위함
        model.addAttribute("searched", true);
        return "step5";
    }
}
