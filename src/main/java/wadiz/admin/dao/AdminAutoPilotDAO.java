package wadiz.admin.dao;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.*;
import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import wadiz.admin.dto.AdminStatDTO;
import wadiz.common.DBManager;
import wadiz.product.dto.ProductDTO;

public class AdminAutoPilotDAO {

    private static boolean autoConfigChecked = false;
    private final AdminDAO adminDao = new AdminDAO();
    private String lastApiError = "";

    // =========================================================================
    // [1. 자동화 스위치 테이블 자동 생성 및 설정 관리]
    // =========================================================================
    public void ensureAutoConfigTable(Connection conn) {
        if (autoConfigChecked) return;
        autoConfigChecked = true;
        try (Statement stmt = conn.createStatement()) {
            stmt.executeUpdate(
                "CREATE TABLE IF NOT EXISTS wadiz_admin_auto_config (" +
                "config_key VARCHAR(50) PRIMARY KEY, " +
                "config_val VARCHAR(255) DEFAULT 'ON', " +
                "label VARCHAR(100), " +
                "description VARCHAR(255), " +
                "updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP)"
            );
            String[][] defaults = {
                {"AUTO_APPROVE", "ON", "AI 심사 자동 승인", "AI 적합도 85점 이상 신규 프로젝트를 원클릭/자동 승인합니다."},
                {"AUTO_SETTLE", "ON", "마감 프로젝트 자동 정산", "마감 및 목표 100% 달성 프로젝트의 수수료(20%)·정산(80%)을 자동 승인합니다."},
                {"AUTO_REFUND", "ON", "미달성 마감 자동 일괄 환불", "마감 시점 목표 미달성 프로젝트의 서포터 결제를 자동 환불 처리합니다."},
                {"AUTO_CS_DRAFT", "ON", "1:1 문의 AI 답변 자동 작성", "미답변 문의를 분석해 정중한 답변 초안을 자동으로 준비합니다."},
                {"AUTO_FDS_ALERT", "ON", "이상 결제(FDS) 자동 탐지", "50만 원 이상 고액 결제 및 다빈도 반복 결제를 위험 뱃지로 분류합니다."},
                {"AUTO_VIP_REWARD", "OFF", "VIP 서포터 자동 감사 보상", "누적 펀딩 상위 서포터에게 감사 포인트(3,000P)와 쿠폰(1장)을 지급합니다."},
                {"GEMINI_API_KEY", "", "Gemini AI 연동 키 (선택)", "미입력 시 자체 AI 엔진으로 즉시 작동하며, 입력 시 생성형 AI가 답변합니다."}
            };
            String ins = "INSERT IGNORE INTO wadiz_admin_auto_config (config_key, config_val, label, description) VALUES (?, ?, ?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(ins)) {
                for (String[] row : defaults) {
                    ps.setString(1, row[0]);
                    ps.setString(2, row[1]);
                    ps.setString(3, row[2]);
                    ps.setString(4, row[3]);
                    ps.addBatch();
                }
                ps.executeBatch();
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // 전체 자동화 설정 조회 (key -> [val, label, description])
    public Map<String, String[]> getAutoConfigs() {
        Map<String, String[]> map = new LinkedHashMap<String, String[]>();
        try (Connection conn = DBManager.getConnection()) {
            ensureAutoConfigTable(conn);
            String sql = "SELECT config_key, config_val, label, description FROM wadiz_admin_auto_config";
            try (PreparedStatement ps = conn.prepareStatement(sql); ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    map.put(rs.getString("config_key"), new String[] {
                        rs.getString("config_val"),
                        rs.getString("label"),
                        rs.getString("description")
                    });
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return map;
    }

    // 스위치 ON/OFF 또는 API 키 저장
    public void saveAutoConfig(String key, String value, String adminId) {
        String sql = "UPDATE wadiz_admin_auto_config SET config_val = ? WHERE config_key = ?";
        try (Connection conn = DBManager.getConnection()) {
            ensureAutoConfigTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setString(1, value != null ? value.trim() : "");
                ps.setString(2, key);
                ps.executeUpdate();
            }
            String logDetail = "GEMINI_API_KEY".equals(key)
                ? "Gemini API 키 설정 변경"
                : ("자동화 스위치 [" + key + "] -> " + value);
            adminDao.recordAuditLog(adminId, "AUTO_CONFIG", "SYSTEM", key, logDetail);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    private String getConfigValue(String key) {
        Map<String, String[]> cfgs = getAutoConfigs();
        if (cfgs.containsKey(key) && cfgs.get(key)[0] != null) {
            return cfgs.get(key)[0].trim();
        }
        return "";
    }

    // =========================================================================
    // [2. AI 프로젝트 심사 자동 채점 엔진 (0~100점)]
    // 반환 배열: [0]score, [1]grade(안전/검토필요/위험), [2]summary, [3]suggestedRejectReason
    // =========================================================================
    public Map<Integer, String[]> evaluateAllProjects(List<ProductDTO> projects) {
        Map<Integer, String[]> result = new HashMap<Integer, String[]>();
        if (projects == null) return result;

        String[] bannedWords = {"도박", "불법", "사기", "코인리딩", "성인", "복제", "짝퉁"};

        for (ProductDTO p : projects) {
            int score = 100;
            List<String> issues = new ArrayList<String>();

            String title = p.getTitle() != null ? p.getTitle().trim() : "";
            String maker = p.getMaker() != null ? p.getMaker().trim() : "";
            String msg = p.getCoreMessage() != null ? p.getCoreMessage().trim() : "";
            String thumb = p.getThumbnailUrl() != null ? p.getThumbnailUrl().trim() : "";
            long target = p.getTargetAmount();

            if (title.length() < 6) {
                score -= 20;
                issues.add("프로젝트 제목이 너무 짧습니다(6자 이상 권장)");
            }
            if (maker.isEmpty()) {
                score -= 15;
                issues.add("메이커명이 누락되었습니다");
            }
            if (msg.length() < 10) {
                score -= 15;
                issues.add("핵심 소개 문구가 부족합니다");
            }
            if (thumb.isEmpty()) {
                score -= 20;
                issues.add("대표 썸네일 이미지가 등록되지 않았습니다");
            }
            if (target < 100000) {
                score -= 15;
                issues.add("목표 금액이 최소 기준(10만 원) 미만입니다");
            } else if (target > 500000000L) {
                score -= 10;
                issues.add("목표 금액이 5억 원을 초과하여 추가 증빙 확인이 필요합니다");
            }

            String combined = (title + " " + msg).toLowerCase();
            for (String bad : bannedWords) {
                if (combined.contains(bad)) {
                    score -= 40;
                    issues.add("금지어('" + bad + "')가 감지되었습니다");
                }
            }

            if (score < 0) score = 0;

            String grade;
            String summary;
            String rejectDraft = "";

            if (score >= 85) {
                grade = "안전";
                summary = "즉시 승인 권장 (필수 항목 및 정책 검증 통과)";
            } else if (score >= 65) {
                grade = "검토필요";
                summary = String.join(", ", issues);
                rejectDraft = "안녕하세요, 운영팀입니다. 제출해 주신 프로젝트의 다음 항목 보완 후 재심사를 요청드립니다: " + summary + ".";
            } else {
                grade = "위험";
                summary = String.join(", ", issues);
                rejectDraft = "안녕하세요, 운영팀입니다. 플랫폼 심사 기준 미충족으로 반려되었습니다. 보완 필요 사항: " + summary + ".";
            }

            result.put(p.getId(), new String[] {
                String.valueOf(score), grade, summary, rejectDraft
            });
        }
        return result;
    }

    // =========================================================================
    // [3. 비개발자용 AI 경영 브리핑 & 추천 할 일 자동 생성]
    // =========================================================================
    public List<String> buildDailyBriefing(
            AdminStatDTO stat,
            List<ProductDTO> allProjects,
            Map<Integer, String[]> aiScores,
            List<String[]> settlementList,
            List<String[]> anomalyOrders) {

        List<String> lines = new ArrayList<String>();

        int safePending = 0;
        int riskPending = 0;
        if (allProjects != null) {
            for (ProductDTO p : allProjects) {
                if ("PENDING".equals(p.getStatus())) {
                    String[] sc = aiScores.get(p.getId());
                    int score = (sc != null) ? Integer.parseInt(sc[0]) : 80;
                    if (score >= 85) safePending++;
                    else riskPending++;
                }
            }
        }

        int readySettle = 0;
        int readyRefund = 0;
        if (settlementList != null) {
            for (String[] row : settlementList) {
                int rate = parseIntSafe(row[5], 0);
                int remDay = parseIntSafe(row[8], 1);
                String sStatus = row[10];
                if ("READY".equals(sStatus) && remDay <= 0) {
                    if (rate >= 100) readySettle++;
                    else readyRefund++;
                }
            }
        }

        lines.add(String.format(
            "현재 누적 펀딩 매출은 %,d원이며, 플랫폼 예상 순수익(수수료 20%%)은 %,d원, 메이커 정산 예정액(80%%)은 %,d원입니다.",
            stat.getTotalGmv(), stat.getPlatformFee(), stat.getMakerSettlement()
        ));

        if (stat.getPendingProjects() > 0) {
            lines.add(String.format(
                "심사 대기 중인 신규 프로젝트 %d건 중 %d건은 AI 검증을 통과(85점 이상)해 바로 승인해도 안전합니다.%s",
                stat.getPendingProjects(), safePending,
                (riskPending > 0 ? " 나머지 " + riskPending + "건은 보완 검토가 필요합니다." : "")
            ));
        } else {
            lines.add("현재 심사 대기 중인 프로젝트가 모두 처리되어 운영 상태가 매우 쾌적합니다.");
        }

        if (readySettle > 0 || readyRefund > 0) {
            lines.add(String.format(
                "마감된 프로젝트 중 정산 승인 대기 %d건, 목표 미달성 환불 대상 %d건이 대기 중입니다. 상단 [AI 원클릭 자동 처리]로 한 번에 정리할 수 있습니다.",
                readySettle, readyRefund
            ));
        }

        if (stat.getWaitingQnaCount() > 0) {
            lines.add(String.format(
                "답변을 기다리는 고객 1:1 문의가 %d건 있습니다. CS 메뉴에서 AI가 미리 써둔 답변 초안을 확인하고 버튼만 눌러 등록하세요.",
                stat.getWaitingQnaCount()
            ));
        }

        if (anomalyOrders != null && !anomalyOrders.isEmpty()) {
            lines.add(String.format(
                "고액 또는 반복 결제로 감지된 주의 주문 %d건이 있습니다. [주문·결제 관제 > 이상 거래]에서 확인해 주세요.",
                anomalyOrders.size()
            ));
        }

        return lines;
    }

    // =========================================================================
    // [4. AI 1:1 문의 답변 자동 생성 (자체 엔진 + Gemini API 선택 연동)]
    // =========================================================================
    public String generateCsAnswerDraft(String category, String title, String content) {
        String apiKey = getConfigValue("GEMINI_API_KEY");
        if (!apiKey.isEmpty()) {
            String prompt = "너는 한국 크라우드펀딩 플랫폼의 친절한 고객센터 운영자야. "
                          + "아래 고객 문의에 대해 정중하고 명확한 답변을 3~4문장으로 작성해줘.\n"
                          + "카테고리: " + category + "\n제목: " + title + "\n내용: " + content;
            String aiReply = callGeminiApi(apiKey, prompt);
            if (aiReply != null && !aiReply.isEmpty()) {
                return aiReply;
            }
        }

        // API 키 미설정 시 0.1초 즉시 동작하는 규칙 기반 AI 초안 생성기
        String text = ((category != null ? category : "") + " " + (title != null ? title : "") + " " + (content != null ? content : "")).toLowerCase();

        if (text.contains("환불") || text.contains("취소") || text.contains("카드") || text.contains("결제")) {
            return "안녕하세요, 고객센터 운영팀입니다. 문의하신 결제 및 환불 건 확인 도와드리겠습니다. "
                 + "펀딩 취소 접수 시 즉시 PG사 승인 취소가 진행되며, 카드사 정책에 따라 영업일 기준 2~4일 이내에 한도 복구 및 환불이 완료됩니다. "
                 + "추가로 확인이 필요한 주문번호가 있으시면 언제든 말씀해 주세요. 감사합니다.";
        }
        if (text.contains("배송") || text.contains("주소") || text.contains("리워드") || text.contains("택배")) {
            return "안녕하세요, 서포터님! 리워드 배송 및 배송지 관련 문의 감사합니다. "
                 + "현재 제작 및 배송 준비 단계에 있는 주문은 [마이페이지 > 주문 상세]에서 배송 현황을 실시간으로 확인하실 수 있으며, "
                 + "발송 전이라면 요청하신 변경 주소로 즉시 반영해 드리겠습니다. 소중한 리워드를 안전하게 받아보실 수 있도록 꼼꼼히 챙기겠습니다.";
        }
        if (text.contains("심사") || text.contains("메이커") || text.contains("입점") || text.contains("정산")) {
            return "안녕하세요, 메이커 지원팀입니다. 프로젝트 개설 및 심사 문의 감사드립니다. "
                 + "제출해 주신 프로젝트는 자동 사전 검증과 운영팀 검토를 거쳐 영업일 기준 1~2일 이내에 승인 결과가 안내됩니다. "
                 + "펀딩 성공 시 플랫폼 수수료(20%)를 제외한 80% 금액이 정산 일정에 맞춰 안전하게 지급됩니다. 감사합니다.";
        }
        return "안녕하세요, 고객센터입니다. 남겨주신 문의 내용을 꼼꼼히 확인했습니다. "
             + "담당 부서에서 서포터님의 요청 사항을 우선 확인하여 빠르게 처리해 드리겠습니다. "
             + "추가로 궁금한 점이나 불편하신 사항이 있으시면 언제든 편하게 문의 남겨주세요. 감사합니다.";
    }

    // =========================================================================
    // [5. 비개발자용 AI 자연어 질문 비서 (JSON 응답)]
    // =========================================================================
 // [5. 비개발자용 AI 자연어 질문 비서] 메서드 교체
    public Map<String, Object> askAiAssistant(String question) {
        Map<String, Object> res = new LinkedHashMap<String, Object>();
        String q = question != null ? question.trim() : "";

        AdminStatDTO stat = adminDao.getAdminStatSummary();
        List<ProductDTO> allProjects = adminDao.getAdminProjects("ALL");
        List<String[]> anomalyOrders = adminDao.getAnomalyOrders();

        int validOrderCnt = Math.max(0, stat.getTotalOrders() - stat.getRefundCount());
        long avgOrderAmt = validOrderCnt > 0 ? (stat.getTotalGmv() / validOrderCnt) : 0L;

        String apiKey = getConfigValue("GEMINI_API_KEY");
        if (!apiKey.isEmpty() && !q.isEmpty()) {
            String context = String.format(
                "현재 플랫폼 실시간 DB 지표: 총 프로젝트 %d건(심사대기 %d건), 총 주문 %d건(정상 결제 %d건), "
              + "누적매출 %,d원, 평균 결제금액(객단가) %,d원, 수수료수익(20%%) %,d원, 메이커정산(80%%) %,d원, "
              + "환불 %d건(%,d원), 총 회원 %d명, 상세조회 %d회, 전환율 %.2f%%, 미답변 문의 %d건, 이상거래 의심 %d건.",
                stat.getTotalProjects(), stat.getPendingProjects(), stat.getTotalOrders(), validOrderCnt,
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getMakerSettlement(),
                stat.getRefundCount(), stat.getRefundedAmount(), stat.getTotalMembers(),
                stat.getTotalViews(), stat.getConversionRate(), stat.getWaitingQnaCount(), anomalyOrders.size()
            );
            String prompt = "너는 개발을 모르는 크라우드펀딩 사이트 운영자를 돕는 친절하고 실전적인 AI 운영 컨설턴트야. "
                          + "아래 실시간 운영 수치를 직접 근거로 삼아서, 운영자의 질문에 구체적이고 도움이 되는 답변을 한국어 3~4문장으로 작성해줘.\n"
                          + context + "\n운영자 질문: " + q;

            String aiReply = callGeminiApi(apiKey, prompt);
            if (aiReply != null && !aiReply.isEmpty()) {
                res.put("answer", aiReply);
                res.put("source", "GEMINI_AI");
                res.put("suggestedTab", detectTabByQuestion(q));
                return res;
            }
            res.put("debugError", lastApiError);
        }

        // 자체 스마트 인텐트 엔진 (일시 혼잡 시에도 자연스럽게 응답)
        String answer;
        String tab = detectTabByQuestion(q);

        if (q.contains("규모") || q.contains("객단가") || q.contains("평균") || q.contains("보통")) {
            answer = String.format(
                "현재 정상 결제 %d건 기준 고객 1건당 평균 결제 금액은 %,d원(누적 매출 %,d원)입니다. [주문 및 결제 관제] 탭에서 건별 결제 내역을 확인하실 수 있습니다.",
                validOrderCnt, avgOrderAmt, stat.getTotalGmv()
            );
        } else if (q.contains("매출") || q.contains("수익") || q.contains("얼마") || q.contains("수수료") || q.contains("정산")) {
            answer = String.format(
                "현재 누적 결제 매출은 %,d원(평균 결제액 %,d원)입니다. 이 중 플랫폼 수익(수수료 20%%)은 %,d원, 메이커 정산 금액(80%%)은 %,d원입니다.",
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getMakerSettlement()
            );
        } else if (q.contains("심사") || q.contains("대기") || q.contains("승인") || q.contains("프로젝트")) {
            answer = String.format("현재 전체 프로젝트는 %d건이며, 심사 대기는 %d건입니다.", stat.getTotalProjects(), stat.getPendingProjects());
        } else if (q.contains("환불") || q.contains("취소") || q.contains("이상") || q.contains("결제")) {
            answer = String.format("전체 주문 %d건(평균 %,d원) 중 환불/취소는 %d건(%,d원), 이상 거래 의심은 %d건입니다.",
                stat.getTotalOrders(), avgOrderAmt, stat.getRefundCount(), stat.getRefundedAmount(), anomalyOrders.size());
        } else if (q.contains("문의") || q.contains("고객") || q.contains("리뷰") || q.contains("cs") || q.contains("CS")) {
            answer = String.format("답변 대기 중인 1:1 문의가 %d건, 등록된 리뷰가 %d건 있습니다.", stat.getWaitingQnaCount(), stat.getTotalComments());
        } else {
            answer = String.format(
                "현재 운영 요약입니다 — 매출 %,d원(평균 결제액 %,d원, 수수료 %,d원) / 심사대기 %d건 / 미답변 문의 %d건 / 이상거래 주의 %d건.",
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getPendingProjects(), stat.getWaitingQnaCount(), anomalyOrders.size()
            );
        }

        res.put("answer", answer);
        res.put("source", "LOCAL_AI");
        res.put("suggestedTab", tab);
        return res;
    }

    private String detectTabByQuestion(String q) {
        if (q.contains("심사") || q.contains("승인") || q.contains("반려") || q.contains("공정")) return "projects";
        if (q.contains("정산") || q.contains("수수료") || q.contains("명세서")) return "settlement";
        if (q.contains("결제") || q.contains("환불") || q.contains("배송") || q.contains("이상")) return "orders";
        if (q.contains("회원") || q.contains("메이커") || q.contains("쿠폰") || q.contains("포인트") || q.contains("제재")) return "crm";
        if (q.contains("문의") || q.contains("리뷰") || q.contains("공지") || q.contains("분쟁") || q.contains("cs") || q.contains("CS")) return "cs";
        if (q.contains("배너") || q.contains("랭킹") || q.contains("카테고리") || q.contains("알림")) return "store";
        if (q.contains("로그") || q.contains("백업") || q.contains("서버") || q.contains("진단")) return "system";
        return "dashboard";
    }

    // =========================================================================
    // [6. 원클릭 오토파일럿 실행 메서드 모음 (비개발자용 자동 처리)]
    // =========================================================================

    // [전체 오토파일럿] ON 상태인 자동화 규칙을 한 번에 일괄 실행
    public String runFullAutoPilot(String adminId) {
        Map<String, String[]> cfgs = getAutoConfigs();
        int approved = 0;
        int settled = 0;
        int refunded = 0;
        int vipRewarded = 0;

        if (isOn(cfgs, "AUTO_APPROVE")) approved = autoApproveSafeProjects(adminId);
        if (isOn(cfgs, "AUTO_SETTLE")) settled = autoSettleClosedProjects(adminId);
        if (isOn(cfgs, "AUTO_REFUND")) refunded = autoRefundFailedProjects(adminId);
        if (isOn(cfgs, "AUTO_VIP_REWARD")) vipRewarded = autoRewardVipUsers(adminId);

        String summary = String.format(
            "AI 오토파일럿 완료 — 안전 프로젝트 %d건 승인, 마감 정산 %d건 완료, 미달성 환불 %d건 처리, VIP 보상 %d명 지급",
            approved, settled, refunded, vipRewarded
        );
        adminDao.recordAuditLog(adminId, "AUTOPILOT_RUN", "SYSTEM", "ALL", summary);
        return summary;
    }

    // [개별 자동화 1] AI 적합도 85점 이상 심사대기 프로젝트 일괄 승인
    public int autoApproveSafeProjects(String adminId) {
        List<ProductDTO> pending = adminDao.getAdminProjects("PENDING");
        Map<Integer, String[]> scores = evaluateAllProjects(pending);
        int count = 0;
        for (ProductDTO p : pending) {
            String[] sc = scores.get(p.getId());
            if (sc != null && parseIntSafe(sc[0], 0) >= 85) {
                adminDao.updateProjectStatusWithReason(p.getId(), "APPROVED", "", adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

    // [개별 자동화 2] 마감 + 100% 이상 달성 프로젝트 일괄 정산 승인 (수수료 20% / 메이커 80%)
    public int autoSettleClosedProjects(String adminId) {
        List<String[]> list = adminDao.getSettlementProjects();
        int count = 0;
        for (String[] row : list) {
            int pid = parseIntSafe(row[0], 0);
            int rate = parseIntSafe(row[5], 0);
            int remDay = parseIntSafe(row[8], 1);
            String sStatus = row[10];
            if ("READY".equals(sStatus) && remDay <= 0 && rate >= 100) {
                adminDao.approveSettlement(pid, adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

    // [개별 자동화 3] 마감 + 100% 미달성 프로젝트 일괄 환불
    public int autoRefundFailedProjects(String adminId) {
        List<String[]> list = adminDao.getSettlementProjects();
        int count = 0;
        for (String[] row : list) {
            int pid = parseIntSafe(row[0], 0);
            int rate = parseIntSafe(row[5], 0);
            int remDay = parseIntSafe(row[8], 1);
            String sStatus = row[10];
            if ("READY".equals(sStatus) && remDay <= 0 && rate < 100) {
                adminDao.bulkRefundUnfundedProject(pid, adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

    // [개별 자동화 4] VIP 상위 서포터(누적 결제 10만 원 이상 또는 상위 5명) 감사 보상 지급
    public int autoRewardVipUsers(String adminId) {
        List<String[]> members = adminDao.getAllMembers();
        int count = 0;
        for (String[] m : members) {
            if (count >= 5) break;
            String uid = m[0];
            String status = m[3];
            long spent = parseLongSafe(m[7], 0L);
            if ("ACTIVE".equals(status) && spent >= 100000L) {
                adminDao.grantUserBenefit(uid, 3000, 1, adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

    // [개별 자동화 5] 미답변 1:1 문의 AI 일괄 답변 등록
    public int autoAnswerAllWaitingQna(String adminId) {
        List<String[]> qnas = adminDao.getAllQnaLogs();
        int count = 0;
        for (String[] q : qnas) {
            if ("WAITING".equals(q[7])) {
                int qnaId = parseIntSafe(q[0], 0);
                String draft = generateCsAnswerDraft(q[1], q[4], q[5]);
                adminDao.answerQna(qnaId, draft, adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

    // =========================================================================
    // [내부 유틸리티: Gemini API 선택 호출 및 파싱 헬퍼]
    // =========================================================================
 // [Gemini API 호출] 503/429 일시 혼잡 시 자동 재시도 포함
    private String callGeminiApi(String apiKey, String prompt) {
        lastApiError = "";
        String[] models = {
            "gemini-3.5-flash-lite",
            "gemini-3.5-flash",
            "gemini-4-hydrogen"
        };

        for (String model : models) {
            for (int attempt = 1; attempt <= 2; attempt++) {
                HttpURLConnection conn = null;
                try {
                    URL url = new URL("https://generativelanguage.googleapis.com/v1beta/models/" + model + ":generateContent");
                    conn = (HttpURLConnection) url.openConnection();
                    conn.setRequestMethod("POST");
                    conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
                    conn.setRequestProperty("x-goog-api-key", apiKey.trim());
                    conn.setConnectTimeout(8000);
                    conn.setReadTimeout(25000);
                    conn.setDoOutput(true);

                    JsonObject textPart = new JsonObject();
                    textPart.addProperty("text", prompt);
                    JsonArray parts = new JsonArray();
                    parts.add(textPart);
                    JsonObject contentObj = new JsonObject();
                    contentObj.add("parts", parts);
                    JsonArray contents = new JsonArray();
                    contents.add(contentObj);
                    JsonObject body = new JsonObject();
                    body.add("contents", contents);

                    try (OutputStream os = conn.getOutputStream()) {
                        os.write(body.toString().getBytes(StandardCharsets.UTF_8));
                    }

                    int code = conn.getResponseCode();
                    if (code == 200) {
                        StringBuilder sb = new StringBuilder();
                        try (BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream(), StandardCharsets.UTF_8))) {
                            String line;
                            while ((line = br.readLine()) != null) sb.append(line);
                        }
                        JsonObject json = JsonParser.parseString(sb.toString()).getAsJsonObject();
                        JsonArray resParts = json.getAsJsonArray("candidates")
                                                 .get(0).getAsJsonObject()
                                                 .getAsJsonObject("content")
                                                 .getAsJsonArray("parts");

                        String finalText = "";
                        for (int i = 0; i < resParts.size(); i++) {
                            JsonObject partObj = resParts.get(i).getAsJsonObject();
                            boolean isThought = partObj.has("thought") && partObj.get("thought").getAsBoolean();
                            if (!isThought && partObj.has("text")) {
                                finalText = partObj.get("text").getAsString().trim();
                            }
                        }
                        if (!finalText.isEmpty()) {
                            return finalText;
                        }
                    } else {
                        StringBuilder err = new StringBuilder();
                        if (conn.getErrorStream() != null) {
                            try (BufferedReader br = new BufferedReader(new InputStreamReader(conn.getErrorStream(), StandardCharsets.UTF_8))) {
                                String line;
                                while ((line = br.readLine()) != null) err.append(line);
                            }
                        }
                        lastApiError = "[" + model + " HTTP " + code + "]";
                        System.out.println("[Gemini API 오류 " + attempt + "회차] " + lastApiError + " " + err.toString());

                        // 503(일시 혼잡) 또는 429(요청 과다)면 1초 대기 후 1회 재시도, 그 외(404 등)는 바로 다음 모델로 이동
                        if ((code == 503 || code == 429) && attempt == 1) {
                            Thread.sleep(1000);
                            continue;
                        }
                        break;
                    }
                } catch (Exception e) {
                    lastApiError = "[" + model + " 예외] " + e.getMessage();
                    System.out.println("[Gemini API 예외] " + lastApiError);
                    break;
                } finally {
                    if (conn != null) conn.disconnect();
                }
            }
        }
        return null;
    }

    private boolean isOn(Map<String, String[]> cfgs, String key) {
        return cfgs.containsKey(key) && "ON".equalsIgnoreCase(cfgs.get(key)[0]);
    }

    private int parseIntSafe(String s, int def) {
        try { return Integer.parseInt(s); } catch (Exception e) { return def; }
    }

    private long parseLongSafe(String s, long def) {
        try { return Long.parseLong(s); } catch (Exception e) { return def; }
    }
}