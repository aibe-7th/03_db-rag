package com.example.rag.controller;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

import lombok.RequiredArgsConstructor;

/**
 * QuestionAnswerAdvisor가 검색과 프롬프트 조립을 대신 해 주므로
 * 컨트롤러에는 검색 코드가 한 줄도 없다 — 평범한 ChatClient 호출뿐이다.
 */
@Controller
@RequiredArgsConstructor
public class Step7RagController {

    private final ChatClient ragChatClient;

    @GetMapping("/step7")
    public String form() {
        return "step7";
    }

    @PostMapping("/step7")
    public String ask(@RequestParam String question, Model model) {
        String answer = ragChatClient.prompt()
                .user(question)
                .call()
                .content();
        model.addAttribute("question", question);
        model.addAttribute("answer", answer);
        return "step7";
    }
}
