package com.wizdemo.caseapp.service;

import com.wizdemo.caseapp.model.Case;
import com.wizdemo.caseapp.repo.CaseRepository;
import com.wizdemo.caseapp.web.CaseForm;
import org.springframework.stereotype.Service;

import java.time.Instant;
import java.time.Year;
import java.util.Locale;
import java.util.UUID;

@Service
public class CaseService {

    private final CaseRepository repository;

    public CaseService(CaseRepository repository) {
        this.repository = repository;
    }

    /** Persists a new case and returns it with a generated confirmation number. */
    public Case createCase(CaseForm form) {
        Case entity = new Case();
        entity.setTitle(form.getTitle());
        entity.setDescription(form.getDescription());
        entity.setPriority(form.getPriority());
        entity.setSubmitterName(form.getSubmitterName());
        entity.setSubmitterEmail(form.getSubmitterEmail());
        entity.setCreatedAt(Instant.now());
        entity.setConfirmationNumber(generateConfirmationNumber());
        return repository.save(entity);
    }

    private String generateConfirmationNumber() {
        String suffix = UUID.randomUUID().toString().substring(0, 8).toUpperCase(Locale.ROOT);
        return "CASE-" + Year.now() + "-" + suffix;
    }
}
