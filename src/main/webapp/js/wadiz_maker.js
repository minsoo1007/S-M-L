// 업로드된 이미지 데이터(Base64)를 보관하는 변수
let uploadedImageDataUrl = null;

// 드래그 앤 드롭 이벤트 지원
const dropZone = document.getElementById('fileDropZone');
dropZone.addEventListener('dragover', (e) => {
    e.preventDefault();
    dropZone.style.background = '#e6fcf5';
});
dropZone.addEventListener('dragleave', (e) => {
    e.preventDefault();
    dropZone.style.background = '#f8fffe';
});
dropZone.addEventListener('drop', (e) => {
    e.preventDefault();
    dropZone.style.background = '#f8fffe';
    if (e.dataTransfer.files && e.dataTransfer.files[0]) {
        processImageFile(e.dataTransfer.files[0]);
    }
});

// 파일 선택 시 실행
function handleImageFileSelect(event) {
    const file = event.target.files[0];
    if (file) {
        processImageFile(file);
    }
}

// HTML5 Canvas를 이용해 이미지를 깔끔하게 리사이징(최대 폭 800px) 후 데이터 URL로 변환
function processImageFile(file) {
    if (!file.type.startsWith('image/')) {
        alert('이미지 파일(JPG, PNG, WEBP 등)만 업로드할 수 있습니다.');
        return;
    }

    const reader = new FileReader();
    reader.onload = function(e) {
        const img = new Image();
        img.onload = function() {
            const canvas = document.createElement('canvas');
            const maxWidth = 800;
            let width = img.width;
            let height = img.height;

            if (width > maxWidth) {
                height = Math.round((height * maxWidth) / width);
                width = maxWidth;
            }

            canvas.width = width;
            canvas.height = height;
            const ctx = canvas.getContext('2d');
            ctx.drawImage(img, 0, 0, width, height);

            // 용량 최적화된 JPEG Data URL 생성
            uploadedImageDataUrl = canvas.toDataURL('image/jpeg', 0.85);

            // UI 업데이트: 첨부 완료 표시 & URL 입력창 비활성화 안내
            document.getElementById('fileUploadPrompt').style.display = 'none';
            document.getElementById('fileAttachedInfo').style.display = 'flex';
            document.getElementById('attachedFileName').textContent = file.name + ' (첨부 완료)';
            
            const urlInput = document.getElementById('mk_thumb_url');
            urlInput.style.background = '#f1f3f5';
            urlInput.style.color = '#adb5bd';

            updateMakerPreview();
        };
        img.src = e.target.result;
    };
    reader.readAsDataURL(file);
}

// 첨부된 파일 취소 후 다시 URL 모드로 복귀
function clearUploadedFile(event) {
    if (event) event.stopPropagation();
    uploadedImageDataUrl = null;
    document.getElementById('mk_file_input').value = '';
    document.getElementById('fileUploadPrompt').style.display = 'block';
    document.getElementById('fileAttachedInfo').style.display = 'none';

    const urlInput = document.getElementById('mk_thumb_url');
    urlInput.style.background = '#fff';
    urlInput.style.color = '#212529';

    updateMakerPreview();
}

// URL 입력창을 직접 수정하면 파일 첨부 해제 후 URL 우선 적용
function onUrlInput() {
    if (uploadedImageDataUrl !== null) {
        clearUploadedFile(null);
    }
    updateMakerPreview();
}

const makerMoneyInputs = document.querySelectorAll('[data-maker-money]');

// 쉼표는 화면 표시용으로만 사용하고 실제 계산은 원 단위 정수로 처리한다.
function readMakerMoney(input) {
    const digits = input.value.replace(/,/g, '');
    if (!/^[0-9]+$/.test(digits)) return null;
    const amount = Number(digits);
    return Number.isSafeInteger(amount) ? amount : null;
}

function validateMakerMoney(input) {
    const amount = readMakerMoney(input);
    const min = Number(input.dataset.min);
    const step = Number(input.dataset.step);
    const max = Number(input.dataset.max);
    let message = '';

    if (amount === null) {
        message = '금액을 숫자로 입력해 주세요.';
    } else if (amount < min) {
        message = min.toLocaleString('ko-KR') + '원 이상 입력해 주세요.';
    } else if (amount > max) {
        message = '입력 가능한 최대 금액을 초과했습니다.';
    } else if (amount % step !== 0) {
        message = step.toLocaleString('ko-KR') + '원 단위로 입력해 주세요.';
    }

    input.setCustomValidity(message);
    return message === '';
}

function formatMakerMoney(input, inputType) {
    const value = input.value;
    if (/^[0-9,]*$/.test(value)) {
        const digitsBeforeCaret = value.slice(0, input.selectionStart).replace(/,/g, '').length;
        const formatted = value.replace(/,/g, '').replace(/\B(?=(\d{3})+(?!\d))/g, ',');

        if (formatted !== value) {
            input.value = formatted;
            // 쉼표가 추가/삭제되어도 기존 숫자 기준으로 커서 위치를 유지한다.
            let caret = 0;
            let seen = 0;
            while (caret < formatted.length && seen < digitsBeforeCaret) {
                if (formatted[caret] !== ',') seen++;
                caret++;
            }
            if (inputType === 'deleteContentForward' && formatted[caret] === ',') caret++;
            input.setSelectionRange(caret, caret);
        }
    }
    validateMakerMoney(input);
}

function setMakerMoney(id, amount) {
    const input = document.getElementById(id);
    input.value = amount.toLocaleString('ko-KR');
    validateMakerMoney(input);
}

// 폼 제출 직전 금액 단위와 최종 썸네일 값 확인
function prepareMakerSubmit() {
    for (const input of makerMoneyInputs) {
        if (!validateMakerMoney(input)) {
            input.reportValidity();
            return false;
        }
    }
    const finalInput = document.getElementById('final_thumb_data');
    const urlVal = document.getElementById('mk_thumb_url').value.trim();

    if (uploadedImageDataUrl) {
        finalInput.value = uploadedImageDataUrl;
    } else if (urlVal) {
        finalInput.value = urlVal;
    } else {
        alert('대표 썸네일 이미지 URL을 입력하거나 사진 파일을 업로드해 주세요.');
        return false;
    }
    return true;
}

// 실시간 미리보기 & 정산액 계산 업데이트
function updateMakerPreview() {
    const title = document.getElementById('mk_title').value.trim() || '제목을 입력하면 여기에 실시간으로 표시됩니다';
    const category = document.getElementById('mk_category').value;
    const maker = document.getElementById('mk_maker').value.trim() || '공식메이커';
    const days = document.getElementById('mk_days').value || '30';
    const target = readMakerMoney(document.getElementById('mk_target')) || 0;
    const urlThumb = document.getElementById('mk_thumb_url').value.trim();

    const activeThumb = uploadedImageDataUrl ? uploadedImageDataUrl : urlThumb;

    document.getElementById('prev_title').textContent = title;
    document.getElementById('prev_maker').textContent = maker + ' · ' + category;
    document.getElementById('prev_days').textContent = days + '일 남음';
    document.getElementById('prev_target_card').textContent = target.toLocaleString() + '원';
    
    if (activeThumb) {
        document.getElementById('prev_img').src = activeThumb;
        document.getElementById('final_thumb_data').value = activeThumb;
    }

    const platformFee = Math.round(target * 0.05);
    const pgFee = Math.round(target * 0.03);
    const netPayout = Math.max(0, target - platformFee - pgFee);

    document.getElementById('calc_target').textContent = target.toLocaleString() + '원';
    document.getElementById('calc_platform_fee').textContent = '-' + platformFee.toLocaleString() + '원';
    document.getElementById('calc_pg_fee').textContent = '-' + pgFee.toLocaleString() + '원';
    document.getElementById('calc_net_payout').textContent = netPayout.toLocaleString() + '원';
}

function applyPreset(presetType) {
    clearUploadedFile(null);
    if (presetType === 'tech') {
        document.getElementById('mk_title').value = '[S-M-L 단독] 1초 만에 얼음물 완성! 초소형 스마트 데스크 텀블러';
        document.getElementById('mk_category').value = '생활가전';
        document.getElementById('mk_days').value = 25;
        setMakerMoney('mk_target', 10000000);
        setMakerMoney('mk_price', 49000);
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1546868871-7041f2a55e12?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '책상 위에서 24시간 차가운 온도를 유지해주는 펠티어 반도체 냉각 스마트 텀블러입니다.';
    } else if (presetType === 'beauty') {
        document.getElementById('mk_title').value = '[누적 3억 앵콜] 모공 밀도 200% 케어, 순수 비타민C 고농축 앰플';
        document.getElementById('mk_category').value = '스킨케어';
        document.getElementById('mk_days').value = 14;
        setMakerMoney('mk_target', 5000000);
        setMakerMoney('mk_price', 29000);
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1620916566398-39f1143ab7be?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '자극 없이 피부 깊숙이 흡수되는 리포좀 공법의 프리미엄 데일리 비타민 앰플입니다.';
    } else if (presetType === 'food') {
        document.getElementById('mk_title').value = '설탕 0g인데 꾸덕함 그대로! 벨기에산 다크초코 프로틴 그릭요거트';
        document.getElementById('mk_category').value = '디저트·간식';
        document.getElementById('mk_days').value = 20;
        setMakerMoney('mk_target', 3000000);
        setMakerMoney('mk_price', 18000);
        document.getElementById('mk_thumb_url').value = 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=800&q=80';
        document.getElementById('mk_desc').value = '당류 걱정 없이 맛있기는 고단백 수제 그릭요거트 & 그래놀라 패키지입니다.';
    }
    updateMakerPreview();
}

// 상세 페이지 대신 프로젝트 상태에 맞는 안내를 표시한다.
const projectStatusNotices = {
    PENDING: '현재 관리자 심사가 진행 중입니다. 심사 승인 후 프로젝트 상세 페이지를 확인하실 수 있습니다.',
    REJECTED: '관리자 심사에서 반려된 프로젝트입니다. 마이페이지에서 심사 결과를 확인해 주세요.',
    CANCELED: '취소된 프로젝트입니다. 프로젝트 상세 페이지로 이동할 수 없습니다.'
};
document.querySelectorAll('[data-maker-action="project-status"]').forEach(el => {
    el.addEventListener('click', event => {
        const message = projectStatusNotices[event.currentTarget.dataset.projectStatus];
        if (message) alert(message);
    });
});

// Bind the existing form, preview and upload controls.
document.querySelectorAll('[data-maker-action="preset"]').forEach(el => {
    el.addEventListener('click', event => applyPreset(event.currentTarget.dataset.makerPreset));
});
const makerForm = document.querySelector('[data-maker-action="submit"]');
makerForm.addEventListener('submit', event => {
    if (!prepareMakerSubmit()) event.preventDefault();
});
makerForm.addEventListener('formdata', event => {
    // 화면에는 쉼표를 유지하되 기존 서버 파라미터에는 숫자만 전송한다.
    makerMoneyInputs.forEach(input => {
        const amount = readMakerMoney(input);
        if (amount !== null) event.formData.set(input.name, String(amount));
    });
});
makerMoneyInputs.forEach(input => {
    input.addEventListener('input', event => {
        formatMakerMoney(input, event.inputType);
        updateMakerPreview();
    });
    formatMakerMoney(input);
});
document.querySelectorAll('[data-maker-preview]').forEach(el => {
    el.addEventListener(el.dataset.makerPreview, updateMakerPreview);
});
document.querySelector('[data-maker-action="url"]').addEventListener('input', onUrlInput);
document.querySelector('[data-maker-action="file-open"]').addEventListener('click', () => document.getElementById('mk_file_input').click());
document.querySelector('[data-maker-action="file-select"]').addEventListener('change', handleImageFileSelect);
document.querySelector('[data-maker-action="file-clear"]').addEventListener('click', clearUploadedFile);
