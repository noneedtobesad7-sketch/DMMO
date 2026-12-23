import SwiftUI

struct DownloadsView: View {
    var body: some View {
        VStack(spacing: 0) {
            Text(L10n.t("暂无已下载的作品。"))
                .font(.system(size: 16))
                .foregroundStyle(Color.textSecondary)
                .padding(.top, 28)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Text(L10n.t("已下载视频"))
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)
            }

            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button {
                    // 占位：后续版本加入文件夹管理。
                } label: {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(L10n.t("文件夹"))

                Button {
                    // 占位：有下载内容后再加入排序。
                } label: {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .accessibilityLabel(L10n.t("排序"))
            }
        }
        .appNavigationBar()
    }
}
