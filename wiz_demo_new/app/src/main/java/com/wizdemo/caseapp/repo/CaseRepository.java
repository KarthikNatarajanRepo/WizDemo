package com.wizdemo.caseapp.repo;

import com.wizdemo.caseapp.model.Case;
import org.springframework.data.mongodb.repository.MongoRepository;

public interface CaseRepository extends MongoRepository<Case, String> {
}
