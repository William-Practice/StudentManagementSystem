// WL Student Hub - grade management module
        // 保存原始成绩数据
        var allGradeData = null;
        var allStudentGradesMap = {};
        function loadGradeData() {
            fetch('./api/grades', {
                method: 'GET',
                headers: {
                    'Content-Type': 'application/json;charset=UTF-8',
                }
            })
                .then(response => {
                    if (!response.ok) {
                        throw new Error('网络响应错误: ' + response.status);
                    }
                    return response.json();
                })
                .then(data => {
                    console.log('学生数据加载成功:', data);

                    // 接口返回每个学生的真实课程成绩明细，不再把 stuScore 总评伪装成课程。
                    allStudentGradesMap = {};
                    data.forEach((student) => {
                        // 兼容旧接口字段，避免旧服务未重启时页面出现 undefined。
                        var studentId = student.studentId || student.stuId || student.stu_id;
                        var studentName = student.name || student.studentName || student.stuName || student.stu_name || '-';
                        if (!allStudentGradesMap[studentId]) {
                            var courses = Array.isArray(student.courses)
                                ? student.courses
                                : (Array.isArray(student.scores) ? student.scores : []);
                            // 旧接口只有 student_info.stuScore 时，保留一条明确的总评展示行。
                            if (courses.length === 0) {
                                var overallScore = Number(student.score ?? student.stuScore ?? student.stu_score);
                                if (Number.isFinite(overallScore)) {
                                    courses = [{
                                        courseId: 'TOTAL',
                                        courseName: '总评成绩',
                                        credits: 1,
                                        score: overallScore,
                                        grade: getGrade(overallScore),
                                        isOverall: true
                                    }];
                                }
                            }
                            allStudentGradesMap[studentId] = {
                                studentId: studentId || '-',
                                studentName: studentName,
                                overallScore: Number(student.score ?? student.stuScore ?? student.stu_score),
                                courses: courses
                            };
                        }
                    });

                    // 渲染成绩列表
                    renderGradeList(allStudentGradesMap);
                })
                .catch(error => {
                    console.error('成绩数据加载错误:', error);
                    // 如果加载失败，显示空列表
                    renderGradeList({});
                });
        }

        function renderGradeList(studentGradesMap) {
            var str = "";
            var studentKeys = Object.keys(studentGradesMap);

            if (studentKeys.length === 0) {
                str = '<div class="text-center py-8 text-gray-500"><i class="fa fa-inbox text-4xl mb-2"></i><p>暂无成绩数据</p></div>';
            } else {
                studentKeys.forEach((studentKey) => {
                    var student = studentGradesMap[studentKey];
                    // 计算该学生的平均分
                    var totalScore = 0;
                    var totalCredit = 0;
                    student.courses.forEach(function (course) {
                        var score = Number(course.score);
                        var credit = Number(course.credits ?? course.credit);
                        if (Number.isFinite(score) && Number.isFinite(credit) && credit > 0) {
                            totalScore += score * credit;
                            totalCredit += credit;
                        }
                    });
                    var avgScore = totalCredit > 0
                        ? (totalScore / totalCredit).toFixed(1)
                        : (Number.isFinite(student.overallScore) ? student.overallScore.toFixed(1) : '-');

                    // 学生卡片
                    str += "<div class=\"glass-effect rounded-2xl p-5 card-shadow border border-white/50 mb-4 hover:scale-[1.01] transition-transform\">\n" +
                        "                <div class=\"flex items-center justify-between mb-4 pb-4 border-b-2 border-gray-200\">\n" +
                        "                    <div class=\"flex items-center space-x-4\">\n" +
                        "                        <div class=\"bg-gradient-to-r from-teal-500 to-cyan-500 p-3 rounded-xl shadow-lg\">\n" +
                        "                            <i class=\"fa fa-user text-white text-xl\"></i>\n" +
                        "                        </div>\n" +
                        "                        <div>\n" +
                        "                            <h3 class=\"text-lg font-bold text-gray-800\">" + student.studentName + "</h3>\n" +
                        "                            <p class=\"text-sm text-gray-500\">学号: " + student.studentId + " · 共 " + student.courses.length + " 门课程</p>\n" +
                        "                        </div>\n" +
                        "                    </div>\n" +
                        "                    <div class=\"text-right bg-gradient-to-r from-teal-50 to-cyan-50 px-4 py-2 rounded-xl border border-teal-200\">\n" +
                        "                        <div class=\"text-2xl font-bold text-teal-600\">" + avgScore + "</div>\n" +
                        "                        <div class=\"text-xs text-gray-500\">平均分</div>\n" +
                        "                    </div>\n" +
                        "                </div>\n" +
                        "                <div class=\"space-y-2\">\n";

                    // 课程表头
                    str += "                    <div class=\"grid grid-cols-12 text-xs font-semibold text-gray-600 pb-2 mb-2 bg-gradient-to-r from-teal-50 to-cyan-50 -mx-5 px-5 py-2 rounded-lg\">\n" +
                        "                        <div class=\"col-span-4 flex items-center\"><i class=\"fa fa-book mr-2 text-teal-500\"></i>课程名称</div>\n" +
                        "                        <div class=\"col-span-2 text-center\"><i class=\"fa fa-star mr-2 text-teal-500\"></i>学分</div>\n" +
                        "                        <div class=\"col-span-2 text-center\"><i class=\"fa fa-trophy mr-2 text-teal-500\"></i>成绩</div>\n" +
                        "                        <div class=\"col-span-2 text-center\"><i class=\"fa fa-certificate mr-2 text-teal-500\"></i>等级</div>\n" +
                        "                        <div class=\"col-span-2 text-center\">操作</div>\n" +
                        "                    </div>\n";

                    // 该学生的所有课程成绩
                    student.courses.forEach(function (course) {
                        var scoreClass = course.score >= 90 ? 'text-green-600' : (course.score >= 80 ? 'text-teal-600' : (course.score >= 70 ? 'text-gray-600' : 'text-yellow-600'));
                        var gradeBg = course.score >= 90 ? 'bg-green-100 text-green-700' : (course.score >= 80 ? 'bg-teal-100 text-teal-700' : (course.score >= 70 ? 'bg-gray-100 text-gray-700' : 'bg-yellow-100 text-yellow-700'));

                        str += "                    <div class=\"grid grid-cols-12 items-center text-sm py-3 border-b border-gray-100 table-row-hover rounded-lg px-2\" data-score-id=\"" + course.courseId + "\" data-student-id=\"" + student.studentId + "\">\n" +
                            "                        <div class=\"col-span-4 text-gray-800 font-medium flex items-center\"><i class=\"fa fa-book-open mr-2 text-teal-400\"></i>" + course.courseName + "</div>\n" +
                        "                        <div class=\"col-span-2 text-center text-gray-600\">" + (course.credits ?? course.credit ?? '-') + "</div>\n" +
                            "                        <div class=\"col-span-2 text-center " + scoreClass + " font-bold\">" + course.score + "</div>\n" +
                            "                        <div class=\"col-span-2 text-center\">\n" +
                            "                            <span class=\"grade-tag " + gradeBg + "\">" + getGrade(course.score) + "</span>\n" +
                            "                        </div>\n" +
                        "                        <div class=\"col-span-2 text-center flex justify-center space-x-2\">" +
                        (course.isOverall ? "                            <span class=\"text-gray-400\">—</span>\n" :
                        "                            <button onclick=\"editScore(" + course.courseId + ", '" + course.courseName.replace(/'/g, "\\'") + "', " + course.score + ")\" class=\"bg-transparent text-teal-600 hover:text-teal-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center\" style=\"background-color: transparent !important; border: none !important;\" title=\"修改\">\n" +
                        "                                <i class=\"fa fa-edit text-lg\"></i>\n" +
                        "                            </button>\n" +
                        "                            <button onclick=\"deleteScore(" + course.courseId + ")\" class=\"bg-transparent text-teal-600 hover:text-teal-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center\" style=\"background-color: transparent !important; border: none !important;\" title=\"删除\">\n" +
                        "                                <i class=\"fa fa-trash text-lg\"></i>\n" +
                        "                            </button>\n") +
                        "                        </div>\n" +
                            "                    </div>\n";
                    });

                    str += "                </div>\n" +
                        "            </div>\n";
                });
            }

            if (document.getElementById('stu_list')) {
                document.getElementById('stu_list').innerHTML = str;
            }
        }

        // 查询成绩
        function searchGrades() {
            var searchText = document.getElementById('searchGradeInput').value.trim().toLowerCase();
            if (searchText === '') {
                renderGradeList(allStudentGradesMap);
                return;
            }

            // 过滤学生
            var filteredMap = {};
            Object.keys(allStudentGradesMap).forEach(function (studentKey) {
                var student = allStudentGradesMap[studentKey];
                if (student.studentName.toLowerCase().includes(searchText)) {
                    filteredMap[studentKey] = student;
                }
            });

            renderGradeList(filteredMap);
        }

        // 重置成绩查询
        function resetGradeSearch() {
            document.getElementById('searchGradeInput').value = '';
            renderGradeList(allStudentGradesMap);
        }

        // 支持回车键查询成绩
        document.addEventListener('DOMContentLoaded', function () {
            var searchGradeInput = document.getElementById('searchGradeInput');
            if (searchGradeInput) {
                searchGradeInput.addEventListener('keypress', function (e) {
                    if (e.key === 'Enter') {
                        searchGrades();
                    }
                });
            }

            // 添加这一行来自动加载数据
            loadGradeData();
        });

        // 根据分数获取等级
        function getGrade(score) {
            if (score >= 90) return 'A';
            if (score >= 80) return 'B';
            if (score >= 70) return 'C';
            if (score >= 60) return 'D';
            return 'F';
        }

        // 页面加载时初始化成绩数据
        document.addEventListener('DOMContentLoaded', function () {
            loadGradeData();
        });
        document.getElementById('addGradeForm').addEventListener('submit', function (e) {
            e.preventDefault();
            var formData = new FormData(this);
            var bodyData = Object.fromEntries(formData.entries());
            bodyData.action = 'addGrade';

            fetch('/demoStu/hello-servlet', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json;charset=UTF-8',
                },
                body: JSON.stringify(bodyData)
            })
                .then(response => response.json())
                .then(data => {
                    if (data == 1 || data.success) {
                        alert('成绩添加成功！');
                        closeModal('addGradeModal');
                        document.getElementById('addGradeForm').reset();
                        location.reload();
                    } else {
                        alert('成绩添加失败！');
                    }
                })
                .catch(error => {
                    console.error('错误:', error);
                    alert('成绩添加失败！');
                });
        });

        document.getElementById('editScoreForm').addEventListener('submit', function (e) {
            e.preventDefault();
            var formData = new FormData(this);
            var bodyData = Object.fromEntries(formData.entries());
            bodyData.action = 'updateScore';

            fetch('/demoStu/hello-servlet', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json;charset=UTF-8',
                },
                body: JSON.stringify(bodyData)
            })
                .then(response => response.json())
                .then(data => {
                    if (data == 1 || data.success) {
                        alert('分数修改成功！');
                        closeModal('editScoreModal');
                        location.reload(); // 重新加载页面
                    } else {
                        alert('分数修改失败！');
                    }
                })
                .catch(error => {
                    console.error('错误:', error);
                    alert('分数修改失败！');
                });
        });
