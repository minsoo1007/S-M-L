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
import javax.mail.*;
import javax.mail.internet.*;
import java.time.LocalTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.DayOfWeek;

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
                {"GEMINI_API_KEY", "", "Gemini AI 연동 키 (선택)", "미입력 시 자체 AI 엔진으로 즉시 작동하며, 입력 시 생성형 AI가 답변합니다."},
                {"ALERT_EMAIL", "", "관리자 알림 수신 이메일", "예외 건(환불 동반 취소·이상 거래·저평점 리뷰) 발생 시 알림을 받을 이메일 주소입니다."}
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
    // [2. AI 프로젝트 3단계 게이트 사전 검증 엔진 (1단계: 필수체크 / 2단계: 고위험격리)]
    // 반환 배열: [0]게이트코드(100:통과, 70:고위험보류, 30:필수미달), [1]등급, [2]사유요약, [3]반려초안
    // =========================================================================
    public Map<Integer, String[]> evaluateAllProjects(List<ProductDTO> projects) {
        Map<Integer, String[]> result = new HashMap<Integer, String[]>();
        if (projects == null) return result;

        String[] bannedWords = {"도박", "불법", "사기", "코인리딩", "성인", "복제", "짝퉁"};
        String[] sensitiveWords = {"의료", "질병", "치료", "완치", "수익보장", "수익 보장", "원금보장", "원금 보장", "투자수익"};

        for (ProductDTO p : projects) {
            List<String> failReasons = new ArrayList<String>();
            List<String> holdReasons = new ArrayList<String>();

            String title = p.getTitle() != null ? p.getTitle().trim() : "";
            String maker = p.getMaker() != null ? p.getMaker().trim() : "";
            String msg = p.getCoreMessage() != null ? p.getCoreMessage().trim() : "";
            String thumb = p.getThumbnailUrl() != null ? p.getThumbnailUrl().trim() : "";
            long target = p.getTargetAmount();
            String combined = (title + " " + msg).toLowerCase();

            // [1단계: 필수 요건 체크 (하나라도 걸리면 즉시 반려 대상)]
            if (title.length() < 6) failReasons.add("프로젝트 제목 6자 미만");
            if (maker.isEmpty()) failReasons.add("메이커명 누락");
            if (msg.length() < 10) failReasons.add("핵심 소개 문구 10자 미만");
            if (thumb.isEmpty()) failReasons.add("대표 썸네일 미등록");
            if (target < 100000L) failReasons.add("목표 금액 최소 기준(10만 원) 미만");
            for (String bad : bannedWords) {
                if (combined.contains(bad)) failReasons.add("금지어('" + bad + "') 포함");
            }

            // [2단계: 고위험 건 격리 (사장님 직접 확인 필요)]
            if (target >= 100000000L) holdReasons.add("목표 금액 1억 원 이상 고액 프로젝트");
            for (String sens : sensitiveWords) {
                if (combined.contains(sens)) holdReasons.add("민감 키워드('" + sens + "') 포함");
            }

            if (!failReasons.isEmpty()) {
                String summary = String.join(", ", failReasons);
                String rejectDraft = "안녕하세요, 운영팀입니다. 필수 심사 기준 미충족으로 반려되었습니다. 보완 필요 사항: " + summary + ".";
                result.put(p.getId(), new String[] {"30", "필수미달", "[1단계 반려] " + summary, rejectDraft});
            } else if (!holdReasons.isEmpty()) {
                String summary = String.join(", ", holdReasons);
                String rejectDraft = "안녕하세요, 운영팀입니다. 추가 증빙 확인이 필요한 항목이 있어 보완을 요청드립니다: " + summary + ".";
                result.put(p.getId(), new String[] {"70", "고위험보류", "[2단계 보류] " + summary, rejectDraft});
            } else {
                result.put(p.getId(), new String[] {"100", "통과", "[1·2단계 통과] 필수 요건 및 정책 검증 완료 (3단계 AI 심사 대상)", ""});
            }
        }
        return result;
    }

    // =========================================================================
    // [3. 비개발자용 AI 경영 브리핑 자동 생성]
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
                if ("PENDING".equalsIgnoreCase(p.getStatus())) {
                    String[] sc = aiScores != null ? aiScores.get(p.getId()) : null;
                    int score = (sc != null) ? parseIntSafe(sc[0], 80) : 80;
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
            "현재 누적 정상 결제액은 %,d원이며, 플랫폼 예상 수수료(20%%)는 %,d원, 예상 메이커 정산액(80%%)은 %,d원입니다.",
            stat.getTotalGmv(), stat.getPlatformFee(), stat.getMakerSettlement()
        ));

        if (stat.getPendingProjects() > 0) {
            lines.add(String.format(
                "심사 대기 중인 신규 프로젝트 %d건 중 %d건은 AI 검증을 통과(85점 이상)해 바로 승인해도 안전합니다.%s",
                stat.getPendingProjects(), safePending,
                (riskPending > 0 ? " 나머지 " + riskPending + "건은 보완 검토가 필요합니다." : "")
            ));
        } else {
            lines.add("현재 신규 심사 대기 중인 프로젝트가 모두 처리되어 운영 상태가 쾌적합니다.");
        }

        if (stat.getChangeReqProjects() > 0) {
            lines.add(String.format(
                "판매자가 요청한 프로젝트 수정 신청 %d건, 취소 신청 %d건이 관리자 승인을 기다리고 있습니다. [프로젝트 심사 > 2-5. 수정·취소 신청 승인]에서 처리해 주세요.",
                stat.getEditReqProjects(), stat.getCancelReqProjects()
            ));
        }

        if (readySettle > 0 || readyRefund > 0) {
            lines.add(String.format(
                "마감된 프로젝트 중 정산 승인 대기 %d건, 목표 미달성 환불 대상 %d건이 대기 중입니다. 상단 [AI 추천 작업 한 번에 처리]로 정리할 수 있습니다.",
                readySettle, readyRefund
            ));
        }

        if (stat.getWaitingQnaCount() > 0) {
            lines.add(String.format(
                "답변을 기다리는 고객 1:1 문의가 %d건 있습니다. CS 메뉴에서 AI 답변 초안을 확인하고 버튼만 눌러 등록하세요.",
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
    // [4. AI 1:1 문의 답변 자동 생성]
    // =========================================================================
    public String generateCsAnswerDraft(String category, String title, String content) {
        String systemPrompt = "너는 크라우드펀딩 플랫폼 S-M-L의 친절한 고객센터 운영자야. "
                            + "고객 문의에 대해 정중하고 명확한 답변을 한국어 3~4문장으로 작성해 줘. 마크다운 기호(*, # 등)는 쓰지 마.";
        String userPrompt = "카테고리: " + category + "\n제목: " + title + "\n내용: " + content;

        String aiReply = callLocalOllama(systemPrompt, userPrompt, 250);
        if (aiReply != null && !aiReply.isEmpty()) {
            return aiReply;
        }

        // Ollama가 꺼져 있을 때만 기존 기본 템플릿으로 백업 응답
        String text = ((category != null ? category : "") + " " + (title != null ? title : "") + " " + (content != null ? content : "")).toLowerCase();
        // ... (아래 기존 if문 폴백 코드는 그대로 유지)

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
    // [5. 비개발자용 AI 음성 · 자연어 질문 + 명령 실행형 에이전트]
    // =========================================================================
    public Map<String, Object> askAiAssistant(String question) {
        Map<String, Object> res = new LinkedHashMap<String, Object>();
        String q = question != null ? question.trim() : "";

        AdminStatDTO stat = adminDao.getAdminStatSummary();
        List<ProductDTO> allProjects = adminDao.getAdminProjects("ALL");
        Map<Integer, String[]> aiScores = evaluateAllProjects(allProjects);
        List<String[]> settlementList = adminDao.getSettlementProjects();
        List<String[]> anomalyOrders = adminDao.getAnomalyOrders();

        int validOrderCnt = stat.getSuccessfulOrders();
        long avgOrderAmt = validOrderCnt > 0 ? (stat.getTotalGmv() / validOrderCnt) : 0L;

        // 1) 실행 명령 감지
        attachAgentActionPlan(res, q, stat, allProjects, aiScores, settlementList);

        String actionCmd = res.get("actionCmd") != null ? String.valueOf(res.get("actionCmd")) : "";
        String actionSummary = res.get("actionSummary") != null ? String.valueOf(res.get("actionSummary")) : "";

     // 2) 로컬 Ollama (exaone3.5:2.4b) 호출
        if (!q.isEmpty() && !"READ_BRIEFING".equals(actionCmd)) {
            String context = String.format(
                "현재 플랫폼 실시간 DB 지표: 총 프로젝트 %d건(심사대기 %d건, 판매자 수정신청 %d건, 취소신청 %d건), 총 주문 %d건(정상 결제 %d건), "
              + "누적매출 %,d원, 평균 결제금액(객단가) %,d원, 수수료수익(20%%) %,d원, 메이커정산(80%%) %,d원, "
              + "환불 %d건(%,d원), 총 회원 %d명, 상세조회 %d회, 전환율 %.2f%%, 미답변 문의 %d건, 이상거래 의심 %d건. %s",
                stat.getTotalProjects(), stat.getPendingProjects(), stat.getEditReqProjects(), stat.getCancelReqProjects(),
                stat.getTotalOrders(), validOrderCnt,
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getMakerSettlement(),
                stat.getRefundCount(), stat.getRefundedAmount(), stat.getTotalMembers(),
                stat.getTotalViews(), stat.getConversionRate(), stat.getWaitingQnaCount(), anomalyOrders.size(),
                actionSummary.isEmpty() ? "" : ("감지된 실행 작업: " + actionSummary)
            );
            String systemPrompt = "너는 크라우드펀딩 사이트 'S-M-L'의 운영자를 돕는 친절하고 실전적인 AI 음성 비서야. "
                                + "아래 실시간 운영 수치를 근거로 운영자의 질문이나 지시에 한국어 2~3문장으로 핵심만 자연스럽게 답해줘. "
                                + "음성(TTS)으로 읽어줄 것이므로 마크다운 기호(*, #, - 등)는 절대 쓰지 마.\n"
                                + context;

            String aiReply = callLocalOllama(systemPrompt, q, 220);
            if (aiReply != null && !aiReply.isEmpty()) {
                res.put("answer", aiReply.replaceAll("[*#`]", ""));
                res.put("source", "OLLAMA_AI");
                if (!res.containsKey("suggestedTab")) res.put("suggestedTab", detectTabByQuestion(q));
                return res;
            }
            res.put("debugError", lastApiError);
        }

        // 3) 로컬 스마트 AI 응답 (폴백)
        String answer;
        if (!actionSummary.isEmpty()) {
            answer = actionSummary;
        } else if (q.contains("수정") || (q.contains("취소") && q.contains("신청"))) {
            answer = String.format(
                "현재 판매자 프로젝트 수정 신청은 %d건, 취소 신청은 %d건 접수되어 있습니다. [프로젝트 심사 > 수정·취소 신청 승인] 탭에서 바로 처리할 수 있습니다.",
                stat.getEditReqProjects(), stat.getCancelReqProjects()
            );
            res.put("suggestedTab", "projects");
            res.put("suggestedSub", "proj-5");
        } else if (q.contains("규모") || q.contains("객단가") || q.contains("평균") || q.contains("보통")) {
            answer = String.format(
                "현재 정상 결제 %d건 기준 고객 1건당 평균 결제 금액은 %,d원이며, 누적 매출은 %,d원입니다.",
                validOrderCnt, avgOrderAmt, stat.getTotalGmv()
            );
        } else if (q.contains("매출") || q.contains("수익") || q.contains("얼마") || q.contains("수수료") || q.contains("정산")) {
            answer = String.format(
                "현재 누적 결제 매출은 %,d원(평균 결제액 %,d원)입니다. 플랫폼 수수료 수익은 %,d원, 메이커 정산 금액은 %,d원입니다.",
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getMakerSettlement()
            );
        } else if (q.contains("심사") || q.contains("대기") || q.contains("승인") || q.contains("프로젝트")) {
            answer = String.format(
                "현재 전체 프로젝트는 %d건이며, 신규 심사 대기 %d건, 판매자 수정 신청 %d건, 취소 신청 %d건이 있습니다.",
                stat.getTotalProjects(), stat.getPendingProjects(), stat.getEditReqProjects(), stat.getCancelReqProjects()
            );
        } else if (q.contains("환불") || q.contains("취소") || q.contains("이상") || q.contains("결제")) {
            answer = String.format("전체 주문 %d건 중 환불 상태는 %d건, 취소 상태는 %d건, 이상 거래 의심 건은 %d건입니다.",
                stat.getTotalOrders(), stat.getRefundCount(), stat.getCanceledOrders(), anomalyOrders.size());
        } else if (q.contains("문의") || q.contains("고객") || q.contains("리뷰") || q.contains("cs") || q.contains("CS")) {
            answer = String.format("답변을 기다리는 고객 1대1 문의는 %d건, 등록된 리뷰는 %d건입니다.", stat.getWaitingQnaCount(), stat.getTotalComments());
        } else if (q.contains("서버") || q.contains("상태") || q.contains("오류")) {
            Map<String, String> diag = adminDao.getServerDiagnostics();
            answer = "현재 서버와 데이터베이스 상태는 " + diag.get("dbStatus") + "로 정상 작동 중입니다.";
        } else {
            answer = String.format(
                "현재 누적 매출은 %,d원(평균 %,d원), 수수료 수익은 %,d원이며 심사 대기 %d건, 수정·취소 신청 %d건, 미답변 문의 %d건이 있습니다.",
                stat.getTotalGmv(), avgOrderAmt, stat.getPlatformFee(), stat.getPendingProjects(), stat.getChangeReqProjects(), stat.getWaitingQnaCount()
            );
        }

        res.put("answer", answer);
        res.put("source", "LOCAL_AI");
        if (!res.containsKey("suggestedTab")) res.put("suggestedTab", detectTabByQuestion(q));
        return res;
    }

    private void attachAgentActionPlan(
            Map<String, Object> res,
            String q,
            AdminStatDTO stat,
            List<ProductDTO> allProjects,
            Map<Integer, String[]> aiScores,
            List<String[]> settlementList) {

        String low = q.toLowerCase();
        boolean isExecIntent = low.contains("해줘") || low.contains("해 줘") || low.contains("처리")
                || low.contains("실행") || low.contains("돌려") || low.contains("승인해")
                || low.contains("답장") || low.contains("답변해") || low.contains("뿌려")
                || low.contains("지급") || low.contains("보내") || low.contains("받아")
                || low.contains("다운") || low.contains("저장") || low.contains("읽어")
                || low.contains("일괄") || low.contains("전부") || low.contains("모두") || low.contains("자동");

        if (!isExecIntent) return;

        // 1. 브리핑 읽어주기
        if (low.contains("브리핑") && (low.contains("읽어") || low.contains("들려") || low.contains("말해"))) {
            res.put("actionCmd", "READ_BRIEFING");
            res.put("actionLabel", "📢 오늘의 브리핑 음성 재생");
            res.put("actionDanger", false);
            res.put("suggestedTab", "dashboard");
            res.put("suggestedSub", "dash-1");
            res.put("actionSummary", "오늘의 운영 브리핑을 바로 읽어드리겠습니다.");
            return;
        }

        // 2. 전체 오토파일럿
        if (low.contains("오토파일럿") || low.contains("자동 운영") || low.contains("알아서 다") || low.contains("전체 자동")) {
            res.put("actionCmd", "RUN_AUTOPILOT_ALL");
            res.put("actionLabel", "⚡ AI 전체 오토파일럿 실행");
            res.put("actionDanger", false);
            res.put("suggestedTab", "dashboard");
            res.put("suggestedSub", "dash-1");
            res.put("actionSummary", "켜져 있는 모든 AI 자동 운영 규칙을 한 번에 실행할 준비가 되었습니다.");
            return;
        }

        // 2-5A. 판매자 수정 신청 안전 건 일괄 승인
        if (low.contains("수정") && (low.contains("승인") || low.contains("처리") || low.contains("일괄"))) {
            int safeEditCnt = 0;
            if (allProjects != null) {
                for (ProductDTO p : allProjects) {
                    if ("EDIT_REQ".equalsIgnoreCase(p.getStatus())) {
                        String[] sc = aiScores != null ? aiScores.get(p.getId()) : null;
                        if (sc != null && parseIntSafe(sc[0], 0) >= 85) safeEditCnt++;
                    }
                }
            }
            res.put("suggestedTab", "projects");
            res.put("suggestedSub", "proj-5");
            if (safeEditCnt > 0) {
                res.put("actionCmd", "AUTO_APPROVE_EDIT");
                res.put("actionLabel", "✏️ 안전 수정 신청 " + safeEditCnt + "건 일괄 승인");
                res.put("actionTargetCount", safeEditCnt);
                res.put("actionDanger", false);
                res.put("actionSummary", "AI 검증 85점 이상을 통과한 판매자 프로젝트 수정 신청 " + safeEditCnt + "건을 일괄 승인할 수 있습니다.");
            } else {
                res.put("actionSummary", "현재 자동 승인 가능한 수정 신청 건이 없습니다. 수정·취소 신청 승인 탭에서 직접 확인해 주세요.");
            }
            return;
        }

        // 2-5B. 판매자 취소 신청 안내 (삭제 및 환불 동반 -> 자동 실행 금지, 수동 확인 유도)
        if (low.contains("취소") && (low.contains("신청") || low.contains("프로젝트") || low.contains("삭제"))) {
            res.put("suggestedTab", "projects");
            res.put("suggestedSub", "proj-5");
            res.put("actionSummary", "현재 접수된 판매자 프로젝트 취소 신청은 " + stat.getCancelReqProjects()
                + "건입니다. 프로젝트 삭제 및 서포터 자동 환불이 동반되는 중요 작업이므로 수정·취소 신청 승인 탭에서 확인 후 직접 승인해 주세요.");
            return;
        }

        // 3. 신규 심사 대기 안전 프로젝트 일괄 승인
        if ((low.contains("심사") || low.contains("프로젝트") || low.contains("상품")) && low.contains("승인")) {
            int safeCnt = 0;
            if (allProjects != null) {
                for (ProductDTO p : allProjects) {
                    if ("PENDING".equalsIgnoreCase(p.getStatus())) {
                        String[] sc = aiScores != null ? aiScores.get(p.getId()) : null;
                        if (sc != null && parseIntSafe(sc[0], 0) >= 85) safeCnt++;
                    }
                }
            }
            res.put("suggestedTab", "projects");
            res.put("suggestedSub", "proj-1");
            if (safeCnt > 0) {
                res.put("actionCmd", "AUTO_APPROVE_SAFE");
                res.put("actionLabel", "✅ 안전 프로젝트 " + safeCnt + "건 일괄 승인");
                res.put("actionTargetCount", safeCnt);
                res.put("actionDanger", false);
                res.put("actionSummary", "AI 검증 85점 이상을 통과한 심사 대기 프로젝트 " + safeCnt + "건을 일괄 승인할 수 있습니다.");
            } else {
                res.put("actionSummary", "현재 AI 자동 승인 기준(85점 이상)을 충족하는 심사 대기 프로젝트가 없습니다.");
            }
            return;
        }

        // 4. 미답변 1:1 문의 일괄 답변
        if ((low.contains("문의") || low.contains("고객") || low.contains("cs") || low.contains("질문")) && (low.contains("답변") || low.contains("답장") || low.contains("처리"))) {
            int waiting = stat.getWaitingQnaCount();
            res.put("suggestedTab", "cs");
            res.put("suggestedSub", "cs-1");
            if (waiting > 0) {
                res.put("actionCmd", "AUTO_CS_ANSWER_ALL");
                res.put("actionLabel", "💬 미답변 문의 " + waiting + "건 AI 일괄 답변");
                res.put("actionTargetCount", waiting);
                res.put("actionDanger", false);
                res.put("actionSummary", "답변을 기다리는 고객 1대1 문의 " + waiting + "건에 AI 맞춤 답변을 일괄 등록할 수 있습니다.");
            } else {
                res.put("actionSummary", "현재 답변 대기 중인 고객 문의가 모두 처리되어 있습니다.");
            }
            return;
        }

        // 5. 마감 프로젝트 일괄 정산 승인
        if (low.contains("정산") && (low.contains("승인") || low.contains("처리") || low.contains("실행") || low.contains("돌려") || low.contains("일괄"))) {
            int settleCnt = 0;
            if (settlementList != null) {
                for (String[] row : settlementList) {
                    if ("READY".equals(row[10]) && parseIntSafe(row[8], 1) <= 0 && parseIntSafe(row[5], 0) >= 100) settleCnt++;
                }
            }
            res.put("suggestedTab", "settlement");
            res.put("suggestedSub", "settle-2");
            res.put("actionCmd", "AUTO_SETTLE_ALL");
            res.put("actionLabel", "💰 마감 정산 " + settleCnt + "건 일괄 승인");
            res.put("actionTargetCount", settleCnt);
            res.put("actionDanger", false);
            res.put("actionSummary", settleCnt > 0
                ? "마감 및 목표 달성이 완료된 프로젝트 " + settleCnt + "건의 메이커 정산(80%)을 일괄 승인할 수 있습니다."
                : "현재 즉시 정산 가능한 마감·달성 완료 프로젝트가 없습니다.");
            return;
        }

        // 6. 미달성 일괄 환불
        if (low.contains("환불") && (low.contains("일괄") || low.contains("처리") || low.contains("실행") || low.contains("미달성"))) {
            int refundCnt = 0;
            if (settlementList != null) {
                for (String[] row : settlementList) {
                    if ("READY".equals(row[10]) && parseIntSafe(row[8], 1) <= 0 && parseIntSafe(row[5], 0) < 100) refundCnt++;
                }
            }
            res.put("suggestedTab", "settlement");
            res.put("suggestedSub", "settle-4");
            res.put("actionCmd", "AUTO_REFUND_ALL");
            res.put("actionLabel", "🚨 미달성 마감 " + refundCnt + "건 일괄 환불");
            res.put("actionTargetCount", refundCnt);
            res.put("actionDanger", true);
            res.put("actionSummary", refundCnt > 0
                ? "목표 미달성 마감 프로젝트 " + refundCnt + "건의 일괄 환불이 가능합니다. 아래 실행 버튼을 직접 눌러 확정해 주세요."
                : "현재 미달성 일괄 환불 대상 프로젝트가 없습니다.");
            return;
        }

        // 7. VIP 서포터 쿠폰·포인트 일괄 지급
        if ((low.contains("vip") || low.contains("우수") || low.contains("쿠폰") || low.contains("포인트")) && (low.contains("지급") || low.contains("뿌려") || low.contains("보상") || low.contains("줘"))) {
            res.put("suggestedTab", "crm");
            res.put("suggestedSub", "crm-3");
            res.put("actionCmd", "AUTO_VIP_REWARD");
            res.put("actionLabel", "🎁 VIP 감사 포인트·쿠폰 일괄 지급");
            res.put("actionDanger", false);
            res.put("actionSummary", "누적 결제 10만 원 이상 우수 VIP 서포터에게 감사 포인트 3,000점과 쿠폰 1장을 일괄 지급할 수 있습니다.");
            return;
        }

        // 8. 엑셀(CSV) 다운로드
        if (low.contains("엑셀") || low.contains("csv") || low.contains("백업") || low.contains("다운로드")) {
            String target = "orders";
            String label = "📥 주문/매출 엑셀(CSV) 다운로드";
            if (low.contains("정산")) { target = "settlement"; label = "📥 정산 원장 엑셀(CSV) 다운로드"; }
            else if (low.contains("회원") || low.contains("서포터")) { target = "members"; label = "📥 회원 CRM 엑셀(CSV) 다운로드"; }
            else if (low.contains("감사") || low.contains("로그")) { target = "audit"; label = "📥 작업 감사 로그 엑셀(CSV) 다운로드"; }

            res.put("actionCmd", "EXPORT_CSV:" + target);
            res.put("actionLabel", label);
            res.put("actionDanger", false);
            res.put("suggestedTab", "system");
            res.put("suggestedSub", "sys-2");
            res.put("actionSummary", label.replace("📥 ", "") + " 준비가 완료되었습니다.");
        }
    }

    public Map<String, Object> executeAgentCommand(String cmd, String adminId) {
        Map<String, Object> out = new LinkedHashMap<String, Object>();
        if (cmd == null || cmd.isEmpty()) {
            out.put("ok", false);
            out.put("message", "실행할 명령이 지정되지 않았습니다.");
            return out;
        }

        String msg;
        switch (cmd) {
            case "RUN_AUTOPILOT_ALL":
                msg = runFullAutoPilot(adminId);
                break;
            case "AUTO_APPROVE_SAFE": {
                int cnt = autoApproveSafeProjects(adminId);
                msg = cnt > 0 ? "AI 검증 통과 프로젝트 " + cnt + "건의 승인이 완료되었습니다." : "승인할 안전 대기 프로젝트가 없습니다.";
                break;
            }
            case "AUTO_APPROVE_EDIT": {
                int cnt = autoApproveSafeEditRequests(adminId);
                msg = cnt > 0 ? "AI 검증 통과 판매자 수정 신청 " + cnt + "건의 승인이 완료되었습니다." : "승인할 안전 수정 신청 건이 없습니다.";
                break;
            }
            case "AUTO_CS_ANSWER_ALL": {
                int cnt = autoAnswerAllWaitingQna(adminId);
                msg = cnt > 0 ? "미답변 고객 문의 " + cnt + "건에 AI 답변을 모두 등록했습니다." : "처리할 미답변 문의가 없습니다.";
                break;
            }
            case "AUTO_SETTLE_ALL": {
                int cnt = autoSettleClosedProjects(adminId);
                msg = cnt > 0 ? "마감 달성 프로젝트 " + cnt + "건의 메이커 정산 승인을 완료했습니다." : "정산 승인할 마감 프로젝트가 없습니다.";
                break;
            }
            case "AUTO_REFUND_ALL": {
                int cnt = autoRefundFailedProjects(adminId);
                msg = cnt > 0 ? "목표 미달성 프로젝트 " + cnt + "건의 일괄 환불을 완료했습니다." : "일괄 환불 대상 프로젝트가 없습니다.";
                break;
            }
            case "AUTO_VIP_REWARD": {
                int cnt = autoRewardVipUsers(adminId);
                msg = cnt > 0 ? "우수 VIP 서포터 " + cnt + "명에게 감사 포인트와 쿠폰을 지급했습니다." : "현재 조건에 해당하는 VIP 서포터가 없습니다.";
                break;
            }
            case "SMART_BATCH_REVIEW":
                msg = runSmartBatchReview(adminId);
                break;
                
            default:
                out.put("ok", false);
                out.put("message", "지원하지 않는 실행 명령입니다.");
                return out;
        }

        out.put("ok", true);
        out.put("message", msg);
        out.put("reload", true);
        return out;
    }

    private String detectTabByQuestion(String q) {
        if (q.contains("심사") || q.contains("승인") || q.contains("반려") || q.contains("공정") || q.contains("수정")) return "projects";
        if (q.contains("정산") || q.contains("수수료") || q.contains("명세서")) return "settlement";
        if (q.contains("결제") || q.contains("환불") || q.contains("배송") || q.contains("이상")) return "orders";
        if (q.contains("회원") || q.contains("메이커") || q.contains("쿠폰") || q.contains("포인트") || q.contains("제재")) return "crm";
        if (q.contains("문의") || q.contains("리뷰") || q.contains("공지") || q.contains("분쟁") || q.contains("cs") || q.contains("CS")) return "cs";
        if (q.contains("배너") || q.contains("랭킹") || q.contains("카테고리") || q.contains("알림")) return "store";
        if (q.contains("로그") || q.contains("백업") || q.contains("서버") || q.contains("진단")) return "system";
        return "dashboard";
    }

    // =========================================================================
    // [6. 원클릭 오토파일럿 실행 메서드 모음]
    // =========================================================================
    public String runFullAutoPilot(String adminId) {
        Map<String, String[]> cfgs = getAutoConfigs();
        String reviewSummary = "";
        int settled = 0;
        int refunded = 0;
        int qnaAnswered = 0;
        int vipRewarded = 0;

        if (isOn(cfgs, "AUTO_APPROVE")) reviewSummary = runSmartBatchReview(adminId);
        if (isOn(cfgs, "AUTO_SETTLE")) settled = autoSettleClosedProjects(adminId);
        if (isOn(cfgs, "AUTO_REFUND")) refunded = autoRefundFailedProjects(adminId);
        if (isOn(cfgs, "AUTO_CS_DRAFT")) qnaAnswered = autoAnswerAllWaitingQna(adminId);
        if (isOn(cfgs, "AUTO_VIP_REWARD")) vipRewarded = autoRewardVipUsers(adminId);

        String summary = String.format(
            "AI 무인 오토파일럿 완료 — [%s] / 마감 정산 %d건, 미달성 환불 %d건, 문의 답변 %d건, VIP 보상 %d명",
            reviewSummary.isEmpty() ? "심사 자동화 OFF" : reviewSummary,
            settled, refunded, qnaAnswered, vipRewarded
        );
        adminDao.recordAuditLog(adminId, "AUTOPILOT_RUN", "SYSTEM", "ALL", summary);
        return summary;
    }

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

 // 무결제(서포터 0명) 안전 수정 신청만 AI 자동 승인 (결제자 있으면 관리자 직접 확인)
    public int autoApproveSafeEditRequests(String adminId) {
        List<ProductDTO> editReqs = adminDao.getAdminProjects("EDIT_REQ");
        Map<Integer, String[]> scores = evaluateAllProjects(editReqs);
        int count = 0;
        for (ProductDTO p : editReqs) {
            String[] sc = scores.get(p.getId());
            if (sc != null && parseIntSafe(sc[0], 0) >= 85 && p.getSupporters() == 0 && p.getTotalAmount() == 0) {
                adminDao.approveEditRequest(p.getId(), adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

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
    
 // 무결제(서포터 0명) 취소 신청만 환불 리스크 없이 자동 승인
    public int autoApproveSafeCancelRequests(String adminId) {
        List<ProductDTO> cancelReqs = adminDao.getAdminProjects("CANCEL_REQ");
        int count = 0;
        for (ProductDTO p : cancelReqs) {
            if (p.getSupporters() == 0 && p.getTotalAmount() == 0) {
                adminDao.approveCancelRequest(p.getId(), adminId + "(AI)");
                count++;
            }
        }
        return count;
    }

 // 대량 프로젝트 3단계 게이트 일괄 심사 (1단계 필수미달 반려 / 2단계 고위험 보류 / 3단계 LLM 문맥 심사)
    public String runSmartBatchReview(String adminId) {
        List<ProductDTO> pendingList = adminDao.getAdminProjects("PENDING");
        Map<Integer, String[]> gateResults = evaluateAllProjects(pendingList);

        int approved = 0;
        int rejected = 0;
        int held = 0;

        for (ProductDTO p : pendingList) {
            String[] gate = gateResults.get(p.getId());
            String gateCode = (gate != null) ? gate[0] : "70";

            if ("30".equals(gateCode)) {
                // [1단계] 필수 요건 미달 / 금지어 -> 즉시 자동 반려
                String reason = (gate != null && !gate[3].isEmpty()) ? gate[3] : "필수 심사 기준 미충족으로 자동 반려되었습니다.";
                adminDao.updateProjectStatusWithReason(p.getId(), "REJECTED", reason, adminId + "(AI-Gate1)");
                rejected++;
            } else if ("70".equals(gateCode)) {
                // [2단계] 고액(1억↑) / 민감 키워드 -> 임의 처리 금지, 사장님 결재 보류
                held++;
            } else {
                // [3단계] 1·2단계 통과 건 -> 로컬 LLM(exaone3.5:2.4b) 문맥 정밀 심사
                String sysPrompt = "너는 크라우드펀딩 심사관이다. 아래 프로젝트의 제목과 스토리가 정상적인 펀딩 기획이면 'APPROVE', "
                                 + "장난글·의미없는 문자열·과장광고·사기 의심이면 'HOLD:의심사유' 형식으로만 한 줄로 답해라.";
                String usrPrompt = "제목: " + p.getTitle() + " / 메이커: " + p.getMaker() + " / 스토리: " + p.getCoreMessage();
                String verdict = callLocalOllama(sysPrompt, usrPrompt, 60);

                if (verdict != null && verdict.toUpperCase().startsWith("APPROVE")) {
                    adminDao.updateProjectStatusWithReason(p.getId(), "APPROVED", "", adminId + "(AI-LLM)");
                    approved++;
                } else {
                    // LLM이 의심(HOLD)했거나 Ollama 응답 실패 시 안전하게 보류 처리
                    held++;
                }
            }
        }

        int editApproved = autoApproveSafeEditRequests(adminId);
        int cancelApproved = autoApproveSafeCancelRequests(adminId);

        String summary = String.format("AI 승인 %d · 필수미달 반려 %d · 고위험/의심 보류 %d · 수정승인 %d · 무결제취소 %d",
            approved, rejected, held, editApproved, cancelApproved);
        adminDao.recordAuditLog(adminId, "AI_BATCH_REVIEW", "PROJECT", "ALL", summary);
        return summary;
    }

    // =========================================================================
    // [7. Gemini API 호출 (지원 모델 순회 + 503 일시 혼잡 자동 재시도)]
    // =========================================================================
 // =========================================================================
    // [7. 로컬 Ollama (exaone3.5:2.4b) 호출 - 빠르고 무료]
    // =========================================================================
    private String callLocalOllama(String systemPrompt, String userPrompt, int maxTokens) {
        lastApiError = "";
        HttpURLConnection conn = null;
        try {
            URL url = new URL("http://localhost:11434/api/chat");
            conn = (HttpURLConnection) url.openConnection();
            conn.setRequestMethod("POST");
            conn.setRequestProperty("Content-Type", "application/json; charset=UTF-8");
            conn.setConnectTimeout(3000);
            conn.setReadTimeout(25000);
            conn.setDoOutput(true);

            JsonObject sysMsg = new JsonObject();
            sysMsg.addProperty("role", "system");
            sysMsg.addProperty("content", systemPrompt);

            JsonObject usrMsg = new JsonObject();
            usrMsg.addProperty("role", "user");
            usrMsg.addProperty("content", userPrompt);

            JsonArray messages = new JsonArray();
            messages.add(sysMsg);
            messages.add(usrMsg);

            JsonObject options = new JsonObject();
            options.addProperty("num_predict", maxTokens);

            JsonObject body = new JsonObject();
            body.addProperty("model", "exaone3.5:2.4b");
            body.addProperty("stream", false);
            body.add("options", options);
            body.add("messages", messages);

            try (OutputStream os = conn.getOutputStream()) {
                os.write(body.toString().getBytes(StandardCharsets.UTF_8));
            }

            if (conn.getResponseCode() == 200) {
                StringBuilder sb = new StringBuilder();
                try (BufferedReader br = new BufferedReader(new InputStreamReader(conn.getInputStream(), StandardCharsets.UTF_8))) {
                    String line;
                    while ((line = br.readLine()) != null) sb.append(line);
                }
                JsonObject json = JsonParser.parseString(sb.toString()).getAsJsonObject();
                if (json.has("message") && json.getAsJsonObject("message").has("content")) {
                    return json.getAsJsonObject("message").get("content").getAsString().trim();
                }
            } else {
                lastApiError = "[Ollama HTTP " + conn.getResponseCode() + "]";
            }
        } catch (Exception e) {
            lastApiError = "[Ollama 연결 실패] " + e.getMessage();
        } finally {
            if (conn != null) conn.disconnect();
        }
        return null;
    }
    
 // =========================================================================
    // [8. 관리자 이메일 자동 알림 (Gmail SMTP - HTML 관제 리포트)]
    // =========================================================================
    public boolean sendEmailNotification(String subject, String htmlBody) {
        String toEmail = getConfigValue("ALERT_EMAIL");
        if (toEmail == null || toEmail.trim().isEmpty()) return false;

        final String fromEmail = "jaemin1303105@gmail.com";
        final String appPassword = "REMOVED";

        Properties props = new Properties();
        props.put("mail.smtp.host", "smtp.gmail.com");
        props.put("mail.smtp.port", "587");
        props.put("mail.smtp.auth", "true");
        props.put("mail.smtp.starttls.enable", "true");
        props.put("mail.smtp.ssl.protocols", "TLSv1.2");

        try {
            Session session = Session.getInstance(props, new Authenticator() {
                @Override
                protected PasswordAuthentication getPasswordAuthentication() {
                    return new PasswordAuthentication(fromEmail, appPassword);
                }
            });

            Message msg = new MimeMessage(session);
            msg.setFrom(new InternetAddress(fromEmail, "S-M-L AI 관제센터", "UTF-8"));
            msg.setRecipients(Message.RecipientType.TO, InternetAddress.parse(toEmail.trim()));
            msg.setSubject(subject);
            // [변경] 일반 텍스트(setText) -> HTML 메일(setContent)
            msg.setContent(htmlBody, "text/html; charset=UTF-8");

            Transport.send(msg);
            return true;
        } catch (Exception e) {
            System.err.println("[이메일 알림 발송 실패] " + e.getMessage());
            e.printStackTrace();
            return false;
        }
    }

    // 예외 건(환불 동반 취소 · FDS 이상거래 · 저평점 리뷰) 감지 시 상세 HTML 메일 발송
    public void checkAndNotifyBossExceptions() {
        // 평일(월~금) 오전 9시 ~ 오후 6시(한국 시간 기준) 외에는 메일 발송 스킵
        ZonedDateTime now = ZonedDateTime.now(ZoneId.of("Asia/Seoul"));
        DayOfWeek day = now.getDayOfWeek();
        LocalTime time = now.toLocalTime();

        if (day == DayOfWeek.SATURDAY || day == DayOfWeek.SUNDAY
                || time.isBefore(LocalTime.of(9, 0)) || time.isAfter(LocalTime.of(18, 0))) {
            return;
        }
        
        List<ProductDTO> allProjects = adminDao.getAdminProjects("ALL");
        List<ProductDTO> paidCancels = new ArrayList<ProductDTO>();
        for (ProductDTO p : allProjects) {
            if ("CANCEL_REQ".equalsIgnoreCase(p.getStatus()) && (p.getSupporters() > 0 || p.getTotalAmount() > 0)) {
                paidCancels.add(p);
            }
        }

        List<String[]> anomalies = adminDao.getAnomalyOrders();
        int fdsCnt = (anomalies != null) ? anomalies.size() : 0;

        List<String[]> disputes = adminDao.getDisputeCases();
        int lowRatingCnt = 0;
        if (disputes != null) {
            for (String[] d : disputes) {
                if ("LOW_RATING".equals(d[0])) lowRatingCnt++;
            }
        }

        int paidCancelCnt = paidCancels.size();
        int total = paidCancelCnt + fdsCnt + lowRatingCnt;
        if (total == 0) return;

        // 관리자 페이지 바로가기 주소 (모바일/외부 PC에서 접속 시 localhost를 10.10.55.92로 변경)
        String adminUrl = "http://localhost:8080/webProject/Admin.wa";
        
        //스마트폰 Gmail이나 팀원 PC에서 메일 버튼을 눌러 접속할 경우: localhost 대신 내 PC IP(10.10.55.92)를 넣어 
        //[http://10.10.55.92:8080/webProject/Admin.wa]
        
        StringBuilder html = new StringBuilder();
        html.append("<div style='font-family:\"Malgun Gothic\",sans-serif; max-width:640px; margin:0 auto; border:1px solid #e5e7eb; border-radius:12px; overflow:hidden; background:#ffffff;'>");

        // 1) 상단 경고 헤더
        html.append("<div style='background:#dc2626; color:#ffffff; padding:20px 24px;'>");
        html.append("<h2 style='margin:0; font-size:18px;'>🚨 [S-M-L AI 관제센터] 사장님 결재 필요</h2>");
        html.append("<p style='margin:6px 0 0; font-size:13px; opacity:0.92;'>즉시 확인이 필요한 예외 건이 총 <strong>")
            .append(total).append("건</strong> 감지되었습니다.</p>");
        html.append("</div>");

        html.append("<div style='padding:22px 24px;'>");

        // 2) 요약 카드 3종
        html.append("<table style='width:100%; border-collapse:collapse; text-align:center; margin-bottom:22px;'><tr>");
        html.append("<td style='width:33%; padding:12px; background:#f9fafb; border:1px solid #e5e7eb;'>환불 동반 취소<br><strong style='font-size:18px; color:#111827;'>")
            .append(paidCancelCnt).append("건</strong></td>");
        html.append("<td style='width:34%; padding:12px; background:#fef2f2; border:1px solid #fecaca; color:#b91c1c;'>이상 거래(FDS)<br><strong style='font-size:18px;'>")
            .append(fdsCnt).append("건</strong></td>");
        html.append("<td style='width:33%; padding:12px; background:#f9fafb; border:1px solid #e5e7eb;'>저평점 리뷰<br><strong style='font-size:18px; color:#111827;'>")
            .append(lowRatingCnt).append("건</strong></td>");
        html.append("</tr></table>");

     // 3) 이상 거래(FDS) 상세 내역 표 (AdminDAO.getAnomalyOrders() 인덱스 기준)
        // [0]orderId, [1]userId, [2]userName, [3]title, [4]amount, [5]payStatus, [6]fundedAt, [7]riskTag
        if (anomalies != null && !anomalies.isEmpty()) {
            html.append("<h3 style='font-size:15px; color:#111827; margin:0 0 10px;'>🔍 감지된 이상 거래(FDS) 상세 내역</h3>");
            html.append("<table style='width:100%; border-collapse:collapse; font-size:12px; margin-bottom:22px;'>");
            html.append("<thead><tr style='background:#f3f4f6; color:#374151;'>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>주문번호</th>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>회원</th>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>프로젝트명</th>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>결제금액</th>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>감지 사유</th>")
                .append("<th style='padding:8px; border:1px solid #e5e7eb;'>발생 시각</th>")
                .append("</tr></thead><tbody>");

            for (String[] row : anomalies) {
                String orderId = row[0];
                String member = row[2] + " (" + row[1] + ")";
                String title = row[3];
                String amountFmt = String.format("%,d원", parseLongSafe(row[4], 0L));
                String riskTag = (row[7] != null && !row[7].isEmpty()) ? row[7] : "이상 패턴 감지";
                String fundedAt = row[6];

                html.append("<tr>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb; text-align:center;'>#").append(orderId).append("</td>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb; text-align:center;'>").append(member).append("</td>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb;'>").append(title).append("</td>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb; text-align:right; font-weight:bold;'>").append(amountFmt).append("</td>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb; color:#dc2626; font-weight:bold; text-align:center;'>").append(riskTag).append("</td>")
                    .append("<td style='padding:8px; border:1px solid #e5e7eb; text-align:center; color:#6b7280;'>").append(fundedAt).append("</td>")
                    .append("</tr>");
            }
            html.append("</tbody></table>");
        }

        // 4) 환불 동반 취소 신청 프로젝트 목록 (있을 때만 표시)
        if (!paidCancels.isEmpty()) {
            html.append("<h3 style='font-size:15px; color:#111827; margin:0 0 10px;'>⚠️ 환불 동반 취소 신청 프로젝트</h3>");
            html.append("<ul style='margin:0 0 22px; padding-left:18px; font-size:13px; color:#374151;'>");
            for (ProductDTO p : paidCancels) {
                html.append("<li style='margin-bottom:6px;'><strong>").append(p.getTitle()).append("</strong> (서포터 ")
                    .append(p.getSupporters()).append("명 / 누적 ")
                    .append(String.format("%,d", p.getTotalAmount())).append("원)</li>");
            }
            html.append("</ul>");
        }

        // 5) 관리자 페이지 바로가기 버튼
        html.append("<div style='text-align:center; margin:26px 0 8px;'>");
        html.append("<a href='").append(adminUrl).append("' ")
            .append("style='display:inline-block; background:#00b2b2; color:#ffffff; text-decoration:none; ")
            .append("padding:13px 30px; border-radius:8px; font-weight:bold; font-size:14px;'>")
            .append("관리자 결재함 바로가기 →</a>");
        html.append("</div>");

        html.append("<p style='margin:16px 0 0; font-size:11px; color:#9ca3af; text-align:center;'>본 메일은 S-M-L 백그라운드 AI 무인 운영 스케줄러에서 자동 발송되었습니다.</p>");
        html.append("</div></div>");

        sendEmailNotification("🚨 [S-M-L 관리자 알림] 사장님 결재 필요 (" + total + "건)", html.toString());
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
