package com.example.rag.controller;

import com.example.rag.service.EmbeddingService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.util.Arrays;

@Controller
@RequiredArgsConstructor
public class Step3EmbeddingController {

    private final EmbeddingService embeddingService;

    @GetMapping("/step3")
    public String form() { return "step3"; }

    @PostMapping("/step3")
    public String embed(@RequestParam String text, Model model) {
        float[] vector = embeddingService.embed(text);

        model.addAttribute("text", text);
        model.addAttribute("dimensions", vector.length);
        model.addAttribute("head", Arrays.toString(Arrays.copyOf(vector, 8)));
        return "step3";
    }
}
