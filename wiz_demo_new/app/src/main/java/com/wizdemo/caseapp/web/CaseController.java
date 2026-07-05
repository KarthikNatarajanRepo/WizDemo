package com.wizdemo.caseapp.web;

import com.wizdemo.caseapp.model.Case;
import com.wizdemo.caseapp.service.CaseService;
import jakarta.validation.Valid;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PostMapping;

@Controller
public class CaseController {

    private final CaseService caseService;

    public CaseController(CaseService caseService) {
        this.caseService = caseService;
    }

    @GetMapping("/")
    public String showForm(Model model) {
        model.addAttribute("caseForm", new CaseForm());
        return "form";
    }

    @PostMapping("/cases")
    public String submitCase(@Valid @ModelAttribute("caseForm") CaseForm caseForm,
                             BindingResult bindingResult,
                             Model model) {
        if (bindingResult.hasErrors()) {
            return "form";
        }
        Case created = caseService.createCase(caseForm);
        model.addAttribute("case", created);
        return "confirmation";
    }
}
