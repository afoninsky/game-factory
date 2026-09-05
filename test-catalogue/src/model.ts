export interface PublishedManifest {
  schemaVersion: 1;
  game: string;
  version: string;
  android: {
    versionCode: number;
    packageName: string;
  };
  gitCommit: string;
  publishedAt: string;
  web: {
    archiveSha256: string;
    treeSha256: string;
    contentPath: string;
  };
  apk: {
    sha256: string;
    size: number;
    path: string;
    filename: string;
  };
}

export interface ChangeEntry {
  hash: string;
  subject: string;
  author: string;
  date: string;
}

export interface FilesystemWebArtifact {
  archivePath: string;
  archiveSha256: string;
  contentPath: string;
  sourceSha256: string;
}

export interface CatalogueAsset {
  root: "repository" | "runtime" | "catalogue";
  path: string;
}

export interface CatalogueVersion {
  version: string;
  versionCode: number;
  lifecycle: string;
  gitCommit?: string;
  manifest?: PublishedManifest;
  filesystemWeb?: FilesystemWebArtifact;
  generatedAt?: string;
  availability: "available" | "unpublished" | "quarantined";
  problem?: string;
}

export interface CatalogueGame {
  slug: string;
  name: string;
  status: string;
  icon?: CatalogueAsset;
  versions: CatalogueVersion[];
}

export interface Catalogue {
  games: CatalogueGame[];
  issueUrl?: string;
}
